package my.pg;

import java.io.IOException;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.sql.Connection;
import java.sql.SQLException;
import java.time.Duration;
import java.util.Base64;

import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;

import com.google.gson.JsonElement;
import com.google.gson.JsonObject;
import com.google.gson.JsonParseException;
import com.google.gson.JsonParser;

import my.dao.MemberCouponDao;
import my.dao.ReservationDao;
import my.model.MemberCoupon;
import my.model.PayCard;
import my.model.Reservation;
import my.util.ConnectionProvider;
import my.util.JdbcUtil;

/*
	토스페이먼츠 카드 결제 (일반결제 / 간편결제) 의 결과 처리
	흐름 : 결제 화면 reserve/payForm.jsp → reserve/reserve.jsp (검사 후 결제 대기 주문을 세션에 저장)
	      → pg/checkout.jsp (토스페이먼츠 결제창) → 카드 인증 성공 /pg/success , 실패·취소 /pg/fail
	/pg/success : ① 세션의 주문과 금액 확인 → ② 그 사이 객실이 찼는지 확인 → ③ 토스페이먼츠 승인 API 호출
	             → ④ 예약 저장 → 예약 확인서로. 저장에 실패하면 승인한 결제를 바로 취소한다.
	※ 테스트 키라서 실제로 돈이 빠져나가지 않는다.
*/
@WebServlet({ "/pg/success", "/pg/fail" })
public class PaymentServlet extends HttpServlet {
	private static final long serialVersionUID = 1L;

	// 토스페이먼츠 API 개별 연동 테스트 키 (클라이언트 키는 결제창 pg/checkout.jsp 에서 씀)
	public static final String CLIENT_KEY = "test_ck_c19De1MI5GoZuUsZOfuWgssWtxg6YzoOuC";
	private static final String SECRET_KEY = "test_sk_c19De1MSSpQWuFqx5EedLeW3lcWuRT2XbG";
	private static final String API = "https://api.tosspayments.com/v1/payments/";

	// 승인 후 예약 저장은 한 번에 한 건씩 (두 사람이 같은 마지막 방을 동시에 결제해도 한 명만 저장되도록)
	private static final Object BOOK_LOCK = new Object();

	private final HttpClient client = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();

	@Override
	protected void doGet(HttpServletRequest req, HttpServletResponse res) throws ServletException, IOException {
		res.setHeader("Cache-Control", "no-store");
		res.setHeader("Referrer-Policy", "no-referrer");   // 주소의 paymentKey 가 다른 사이트로 새지 않게

		HttpSession session = req.getSession(false);
		String loginId = session == null ? null : (String) session.getAttribute("LOGIN");
		if (loginId == null) {
			res.sendRedirect(req.getContextPath() + "/member/loginForm.jsp");
			return;
		}

		String orderId = req.getParameter("orderId");
		PendingOrder order = null;
		if (orderId != null) {
			Object o = session.getAttribute(PendingOrder.SESSION_PREFIX + orderId);
			if (o instanceof PendingOrder && loginId.equals(((PendingOrder) o).getUserId())) {
				order = (PendingOrder) o;
			}
		}

		String message;
		if (req.getServletPath().equals("/pg/fail")) {
			// 결제창을 닫았거나 카드 인증이 실패한 경우 (토스페이먼츠가 code, message 를 붙여 보냄)
			message = "PAY_PROCESS_CANCELED".equals(req.getParameter("code"))
					? "결제를 취소했습니다."
					: "카드 결제에 실패했습니다. 다시 시도해 주세요.";
		} else if (order == null) {
			message = "결제 정보를 찾을 수 없습니다. 결제 화면에서 다시 시도해 주세요.";
		} else {
			message = confirmAndBook(req, order);
			if (message == null) {
				// 성공 : 결제 대기 주문을 지우고 예약 확인서로
				session.removeAttribute(PendingOrder.SESSION_PREFIX + order.getOrderId());
				res.sendRedirect(req.getContextPath() + "/reserve/resDetail.jsp?resId=" + order.getResId() + "&done=1");
				return;
			}
		}

		req.setAttribute("message", message);
		if (order != null && order.getResId() == 0 && order.getBackQuery() != null) {
			req.setAttribute("backUrl", req.getContextPath() + "/reserve/payForm.jsp?" + order.getBackQuery());
		}
		req.getRequestDispatcher("/pg/result.jsp").forward(req, res);
	}

	// 승인 + 예약 저장. 성공하면 null, 실패하면 화면에 보여줄 메시지
	private String confirmAndBook(HttpServletRequest req, PendingOrder order) {
		String paymentKey = req.getParameter("paymentKey");
		if (paymentKey == null || paymentKey.trim().equals("") || paymentKey.length() > 200
				|| !String.valueOf(order.getAmount()).equals(req.getParameter("amount"))) {
			return "주문 정보 또는 결제 금액이 일치하지 않습니다.";
		}

		synchronized (order) {   // 새로 고침 등으로 같은 주문이 동시에 두 번 들어와도 한 번만 처리
			if (order.getResId() > 0) {
				return null;   // 이미 저장까지 끝남 (새로 고침)
			}
			if (order.getPaymentKey() != null && !order.getPaymentKey().equals(paymentKey)) {
				return "결제 식별자가 다릅니다.";
			}
			Reservation res = order.getRes();

			if (!order.isPaid()) {
				// ② 결제창에 있는 사이 객실이 찼거나 쿠폰을 다른 예약에 썼으면 승인하지 않는다 (승인 전이라 돈이 나가지 않음)
				String stale = checkStillAvailable(order);
				if (stale != null) {
					return stale;
				}

				// ③ 승인 요청
				order.setPaymentKey(paymentKey);
				JsonObject body = new JsonObject();
				body.addProperty("paymentKey", paymentKey);
				body.addProperty("orderId", order.getOrderId());
				body.addProperty("amount", order.getAmount());
				HttpRequest call = HttpRequest.newBuilder(URI.create(API + "confirm"))
						.timeout(Duration.ofSeconds(15))
						.header("Authorization", "Basic " + auth())
						.header("Content-Type", "application/json")
						.header("Idempotency-Key", order.getOrderId())   // 같은 주문을 두 번 승인하지 않게
						.POST(HttpRequest.BodyPublishers.ofString(body.toString()))
						.build();
				try {
					HttpResponse<String> response = client.send(call, HttpResponse.BodyHandlers.ofString());
					if (response.statusCode() >= 500) {
						return "승인 결과를 확인하는 중입니다. 이 페이지를 새로 고쳐 주세요.";
					}
					JsonObject p = JsonParser.parseString(response.body()).getAsJsonObject();
					if (response.statusCode() != 200) {
						order.setPaymentKey(null);
						return "카드 결제 승인이 거절되었습니다. (" + text(p, "message") + ")";
					}
					boolean ok = order.getOrderId().equals(text(p, "orderId"))
							&& paymentKey.equals(text(p, "paymentKey"))
							&& "DONE".equals(text(p, "status"))
							&& p.has("totalAmount") && p.get("totalAmount").getAsInt() == order.getAmount();
					if (!ok) {
						return "승인 결과가 주문과 일치하지 않습니다. 호텔로 문의해 주세요.";
					}
					order.setPaid(true);
					res.setPayDetail(payDetailOf(order, p));
				} catch (InterruptedException e) {
					Thread.currentThread().interrupt();
					return "승인 확인이 중단되었습니다. 이 페이지를 새로 고쳐 주세요.";
				} catch (IOException | JsonParseException | IllegalStateException | UnsupportedOperationException e) {
					return "승인 결과를 확인할 수 없습니다. 이 페이지를 새로 고쳐 주세요.";
				}
			}

			// ④ 예약 저장 (승인 직후 한 번 더 빈 방 확인 : 같은 방을 동시에 결제한 경우)
			String error = null;
			synchronized (BOOK_LOCK) {
				Connection conn = null;
				try {
					error = checkStillAvailable(order);
					if (error == null) {
						conn = ConnectionProvider.getConnection();
						order.setResId(new ReservationDao().book(conn, res, order.getMcId(), order.isSaveGuest()));
					}
				} catch (SQLException e) {
					log("예약 저장 실패 (orderId " + order.getOrderId() + ")", e);
					error = "예약을 저장하지 못했습니다.";
				} finally {
					JdbcUtil.close(conn);
				}
			}
			if (error != null) {
				// 돈은 승인됐는데 예약을 못 했으면 결제를 취소한다
				boolean canceled = cancel(order.getPaymentKey(), "객실 마감으로 예약 실패");
				order.setPaid(false);
				return error + (canceled ? " 승인된 결제는 자동으로 취소했습니다." : " 결제 취소에 실패했으니 호텔로 문의해 주세요.");
			}
			return null;
		}
	}

	// 지금도 그 방이 비어 있고 쿠폰을 쓸 수 있나? (괜찮으면 null)
	private String checkStillAvailable(PendingOrder order) {
		Reservation res = order.getRes();
		Connection conn = null;
		try {
			conn = ConnectionProvider.getConnection();
			if (new ReservationDao().countOverlap(conn, res.getRoomId(), res.getCheckIn(), res.getCheckOut()) > 0) {
				return "결제하는 사이 다른 예약이 먼저 들어와 객실이 마감되었습니다. 결제 화면에서 다시 시도해 주세요.";
			}
			if (order.getMcId() != 0) {
				MemberCoupon coupon = new MemberCouponDao().selectById(conn, order.getMcId());
				if (coupon == null || !coupon.isUsable()) {
					return "선택한 쿠폰을 더 이상 쓸 수 없습니다. 결제 화면에서 다시 시도해 주세요.";
				}
			}
			return null;
		} catch (SQLException e) {
			log("빈 방 확인 실패", e);
			return "예약 가능 여부를 확인하지 못했습니다. 잠시 후 다시 시도해 주세요.";
		} finally {
			JdbcUtil.close(conn);
		}
	}

	// 결제 취소 API (전액). 성공하면 true
	private boolean cancel(String paymentKey, String reason) {
		JsonObject body = new JsonObject();
		body.addProperty("cancelReason", reason);
		HttpRequest call = HttpRequest.newBuilder(URI.create(API + paymentKey + "/cancel"))
				.timeout(Duration.ofSeconds(15))
				.header("Authorization", "Basic " + auth())
				.header("Content-Type", "application/json")
				.POST(HttpRequest.BodyPublishers.ofString(body.toString()))
				.build();
		try {
			return client.send(call, HttpResponse.BodyHandlers.ofString()).statusCode() == 200;
		} catch (InterruptedException e) {
			Thread.currentThread().interrupt();
			return false;
		} catch (IOException e) {
			return false;
		}
	}

	// 예약 확인서에 보여줄 결제 상세 (카드번호는 저장하지 않음)
	//   간편결제 : "신한카드 ****1234 / 일시불"  일반결제 : "신한카드 / 3개월"  (카드 대신 토스페이 등으로 냈으면 "토스페이")
	private String payDetailOf(PendingOrder order, JsonObject p) {
		String installment = "일시불";
		String company = null;
		if (p.has("card") && p.get("card").isJsonObject()) {
			JsonObject card = p.getAsJsonObject("card");
			company = PayCard.companyOfTossCode(text(card, "issuerCode"));
			if (card.has("installmentPlanMonths") && card.get("installmentPlanMonths").getAsInt() > 0) {
				installment = card.get("installmentPlanMonths").getAsInt() + "개월";
			}
		} else if (p.has("easyPay") && p.get("easyPay").isJsonObject()) {
			return text(p.getAsJsonObject("easyPay"), "provider");
		}
		if (order.getCardLabel() != null) {
			return order.getCardLabel() + " / " + installment;
		}
		return (company == null ? "카드" : company) + " / " + installment;
	}

	private static String auth() {
		return Base64.getEncoder().encodeToString((SECRET_KEY + ":").getBytes(StandardCharsets.UTF_8));
	}

	// JSON 에서 글자 값 하나 (없거나 null 이면 "")
	private static String text(JsonObject o, String name) {
		JsonElement e = o.get(name);
		return (e == null || e.isJsonNull()) ? "" : e.getAsString();
	}
}
