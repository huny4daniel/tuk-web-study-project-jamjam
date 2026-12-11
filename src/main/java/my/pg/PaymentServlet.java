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

// 토스 결제 성공/실패 후 돌아오는 곳 (수업 PG 예제 흐름 그대로 + 예약 저장)
@WebServlet({ "/pg/success", "/pg/fail" })
public class PaymentServlet extends HttpServlet {
	private static final long serialVersionUID = 1L;

	public static final String CLIENT_KEY = "test_ck_c19De1MI5GoZuUsZOfuWgssWtxg6YzoOuC";   // 결제창 여는 키 (화면에 나가도 됨)
	private static final String SECRET_KEY = "test_sk_c19De1MSSpQWuFqx5EedLeW3lcWuRT2XbG";   // 승인용 키, 서버에만
	private static final String API = "https://api.tosspayments.com/v1/payments/";

	private static final Object BOOK_LOCK = new Object();   // 빈 방 확인 → 저장 을 한 번에 한 명씩

	private final HttpClient client = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();

	@Override
	protected void doGet(HttpServletRequest req, HttpServletResponse res) throws ServletException, IOException {
		res.setHeader("Cache-Control", "no-store");   // 뒤로가기로 다시 안 열리게
		res.setHeader("Referrer-Policy", "no-referrer");

		// 로그인 확인
		HttpSession session = req.getSession(false);
		String loginId = session == null ? null : (String) session.getAttribute("LOGIN");
		if (loginId == null) {
			res.sendRedirect(req.getContextPath() + "/member/loginForm.jsp");
			return;
		}

		// 세션에 있는 내 주문 찾기
		String orderId = req.getParameter("orderId");
		PendingOrder order = null;
		if (orderId != null) {
			Object o = session.getAttribute(PendingOrder.SESSION_PREFIX + orderId);
			if (o instanceof PendingOrder && loginId.equals(((PendingOrder) o).getUserId())) {
				order = (PendingOrder) o;
			}
		}

		String message;
		// 결제창에서 취소/실패
		if (req.getServletPath().equals("/pg/fail")) {
			message = "PAY_PROCESS_CANCELED".equals(req.getParameter("code"))
					? "결제를 취소했습니다."
					: "카드 결제에 실패했습니다. 다시 시도해 주세요.";
		} else if (order == null) {
			message = "결제 정보를 찾을 수 없습니다. 결제 화면에서 다시 시도해 주세요.";
		} else {
			message = confirmAndBook(req, order);   // null 이면 성공
			if (message == null) {
				session.removeAttribute(PendingOrder.SESSION_PREFIX + order.getOrderId());   // 새로고침해도 다시 처리 안 되게
				res.sendRedirect(req.getContextPath() + "/reserve/resDetail.jsp?resId=" + order.getResId() + "&done=1");
				return;
			}
		}

		req.setAttribute("message", message);
		// 실패했으면 결제 화면으로 돌아가는 버튼
		if (order != null && order.getResId() == 0 && order.getBackQuery() != null) {
			req.setAttribute("backUrl", req.getContextPath() + "/reserve/payForm.jsp?" + order.getBackQuery());
		}
		req.getRequestDispatcher("/pg/result.jsp").forward(req, res);
	}

	// 승인 → 예약 저장. 성공하면 null, 실패하면 메시지
	private String confirmAndBook(HttpServletRequest req, PendingOrder order) {
		String paymentKey = req.getParameter("paymentKey");
		if (paymentKey == null || paymentKey.trim().equals("") || paymentKey.length() > 200
				|| !String.valueOf(order.getAmount()).equals(req.getParameter("amount"))) {   // 주소의 금액이 주문 금액이랑 다르면 거절
			return "주문 정보 또는 결제 금액이 일치하지 않습니다.";
		}

		synchronized (order) {   // 같은 주문이 동시에 두 번 오는 경우 대비
			if (order.getResId() > 0) {   // 이미 저장됨
				return null;
			}
			if (order.getPaymentKey() != null && !order.getPaymentKey().equals(paymentKey)) {
				return "결제 식별자가 다릅니다.";
			}
			Reservation res = order.getRes();

			if (!order.isPaid()) {   // 승인은 한 번만
				String stale = checkStillAvailable(order);   // 돈 나가기 전에 방 남았는지 먼저 확인
				if (stale != null) {
					return stale;
				}

				order.setPaymentKey(paymentKey);
				// 승인 요청 (수업 예제랑 같은 방식)
				JsonObject body = new JsonObject();
				body.addProperty("paymentKey", paymentKey);
				body.addProperty("orderId", order.getOrderId());
				body.addProperty("amount", order.getAmount());
				HttpRequest call = HttpRequest.newBuilder(URI.create(API + "confirm"))
						.timeout(Duration.ofSeconds(15))
						.header("Authorization", "Basic " + auth())
						.header("Content-Type", "application/json")
						.header("Idempotency-Key", order.getOrderId())   // 같은 요청 두 번 가도 한 번만 승인
						.POST(HttpRequest.BodyPublishers.ofString(body.toString()))
						.build();
				try {
					HttpResponse<String> response = client.send(call, HttpResponse.BodyHandlers.ofString());
					if (response.statusCode() >= 500) {   // 토스 쪽 오류면 결과 모름
						return "승인 결과를 확인하는 중입니다. 이 페이지를 새로 고쳐 주세요.";
					}
					JsonObject p = JsonParser.parseString(response.body()).getAsJsonObject();
					if (response.statusCode() != 200) {
						order.setPaymentKey(null);
						return "카드 결제 승인이 거절되었습니다. (" + text(p, "message") + ")";
					}
					// 응답이 진짜 우리 주문인지 한 번 더 확인
					boolean ok = order.getOrderId().equals(text(p, "orderId"))
							&& paymentKey.equals(text(p, "paymentKey"))
							&& "DONE".equals(text(p, "status"))
							&& p.has("totalAmount") && p.get("totalAmount").getAsInt() == order.getAmount();
					if (!ok) {
						return "승인 결과가 주문과 일치하지 않습니다. 호텔로 문의해 주세요.";
					}
					order.setPaid(true);
					res.setPayDetail(payDetailOf(order, p));   // 확인서에 카드사 / 할부
				} catch (InterruptedException e) {
					Thread.currentThread().interrupt();
					return "승인 확인이 중단되었습니다. 이 페이지를 새로 고쳐 주세요.";
				} catch (IOException | JsonParseException | IllegalStateException | UnsupportedOperationException e) {
					return "승인 결과를 확인할 수 없습니다. 이 페이지를 새로 고쳐 주세요.";
				}
			}

			String error = null;
			// 마지막 방을 두 명이 동시에 결제하는 경우 때문에 잠금
			synchronized (BOOK_LOCK) {
				Connection conn = null;
				try {
					error = checkStillAvailable(order);   // 승인 사이에 누가 먼저 가져갔는지 다시 확인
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
			// 저장 못 했으면 승인된 결제 취소 (환불)
			if (error != null) {
				boolean canceled = cancel(order.getPaymentKey(), "객실 마감으로 예약 실패");
				order.setPaid(false);
				return error + (canceled ? " 승인된 결제는 자동으로 취소했습니다." : " 결제 취소에 실패했으니 호텔로 문의해 주세요.");
			}
			return null;
		}
	}

	// 그 방이 아직 비어 있고 쿠폰도 쓸 수 있는지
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

	// 결제 취소 API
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

	// 응답에서 카드사, 할부 꺼내기
	private String payDetailOf(PendingOrder order, JsonObject p) {
		String installment = "일시불";
		String company = null;
		if (p.has("card") && p.get("card").isJsonObject()) {
			JsonObject card = p.getAsJsonObject("card");
			company = PayCard.companyOfTossCode(text(card, "issuerCode"));
			if (card.has("installmentPlanMonths") && card.get("installmentPlanMonths").getAsInt() > 0) {
				installment = card.get("installmentPlanMonths").getAsInt() + "개월";
			}
		} else if (p.has("easyPay") && p.get("easyPay").isJsonObject()) {   // 카드 말고 간편결제로 냈을 때
			return text(p.getAsJsonObject("easyPay"), "provider");
		}
		return (company == null ? "카드" : company) + " / " + installment;
	}

	// Basic 인증 : 시크릿키 + ":" 를 base64
	private static String auth() {
		return Base64.getEncoder().encodeToString((SECRET_KEY + ":").getBytes(StandardCharsets.UTF_8));
	}

	// json 값 꺼내기 (없으면 빈 글자)
	private static String text(JsonObject o, String name) {
		JsonElement e = o.get(name);
		return (e == null || e.isJsonNull()) ? "" : e.getAsString();
	}
}
