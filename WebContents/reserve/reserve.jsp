<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*,my.util.*,my.dao.*,my.model.*,my.pg.*" %>
<%@ include file="/inc/loginCheck.jsp" %>
<% request.setCharacterEncoding("utf-8"); %>
<%@ include file="/inc/reserveCheck.jsp" %>
<%--
	예약 처리 (결제 화면 payForm.jsp 에서 [결제하기] 를 누르면 넘어옴)
	순서 : ① 검사 + 객실 배정 + 금액 계산 (inc/reserveCheck.jsp 를 한 번 더 실행 → 화면을 거치지 않고 들어와도 막힘)
	      → ② 동의·금액 확인 → ③ 예약 내용 만들기 → ④ 결제 방법에 따라
	         계좌이체 : 바로 저장 + 객실 예약 수 +1 → 예약 확인서로 이동
	         일반결제 / 간편결제 : 저장하지 않고 결제 대기 주문(my.pg.PendingOrder)을 세션에 넣은 뒤 토스페이먼츠 결제창(pg/checkout.jsp)으로
	                              → 결제 승인이 끝나면 my.pg.PaymentServlet 이 저장한다
	배정되는 객실(room)은 지금 이 순간 그 유형·전망의 빈 방 중 호실 번호가 가장 낮은 방이다.
--%>
<%
	String loginId = (String) session.getAttribute("LOGIN");
	String payMethod = request.getParameter("payMethod");
	String error = checkError;

	// ② 취소 규정 동의
	if (error == null && !"1".equals(request.getParameter("agree"))) {
		error = "취소 규정을 확인하고 결제에 동의해 주세요.";
	}
	// ②-1 결제 화면에서 본 금액과 지금 계산한 금액이 다르면 (그 사이 남은 방·쿠폰이 바뀐 경우) 다시 확인하게 한다
	if (error == null && !String.valueOf(payTotal).equals(request.getParameter("expectTotal"))) {
		error = "그 사이 남은 객실이 바뀌어 결제 금액이 달라졌습니다. 결제 화면을 새로 고쳐 금액을 다시 확인해 주세요.";
	}

	// ③ 결제 방법 (일반결제 / 간편결제 / 계좌이체 만 허용)
	//   카드 정보는 우리 화면에서 받지 않는다 : 일반결제는 토스페이먼츠 결제창에서 카드를 고르고,
	//   간편결제는 마이페이지에 등록한 카드의 카드사 결제창을 바로 연다
	String payDetail = null;
	PayCard payCard = null;   // 간편결제로 고른 등록 카드
	if ("간편결제".equals(payMethod)) {
		String cardIdStr = request.getParameter("cardId");
		if (cardIdStr != null && !cardIdStr.equals("")) {
			// 폼에서는 번호만 받고, 본인 카드인지 DB 에서 확인한 뒤 카드사·끝 4자리를 가져온다
			Connection cardConn = ConnectionProvider.getConnection();
			try {
				payCard = new PayCardDao().selectMine(cardConn, Integer.parseInt(cardIdStr), loginId);
			} catch (NumberFormatException e) {
				payCard = null;
			} finally {
				JdbcUtil.close(cardConn);
			}
		}
		if (payCard == null && error == null) {
			error = "간편결제에 사용할 등록 카드를 선택해 주세요.";
		}
		if (payCard != null) {
			payDetail = payCard.getLabel();   // 승인 후 할부 개월까지 붙여 다시 채움 (PaymentServlet)
		}
	} else if ("일반결제".equals(payMethod)) {
		payDetail = "카드";   // 승인 후 카드사·할부로 다시 채움 (PaymentServlet)
	} else if ("계좌이체".equals(payMethod)) {
		payDetail = "입금자 " + request.getParameter("depositor") + " · 잠잠은행 000-0000-0000";
	} else if (error == null) {
		error = "결제 방법을 선택해 주세요.";
	}

	// 투숙객 이름·연락처 (비어 있으면 안 됨)
	String guestName = request.getParameter("guestName") == null ? "" : request.getParameter("guestName").trim();
	String guestPhone = request.getParameter("guestPhone") == null ? "" : request.getParameter("guestPhone").trim();
	if (error == null && (guestName.equals("") || guestPhone.equals(""))) {
		error = "투숙객 이름과 연락처를 입력해 주세요.";
	}
	if (guestName.length() > 50) guestName = guestName.substring(0, 50);
	if (guestPhone.length() > 20) guestPhone = guestPhone.substring(0, 20);

	if (error == null) {
		// 저장할 예약 내용
		Reservation res = new Reservation();
		res.setUserId(loginId);
		res.setRoomId(room.getRoomId());       // 자동 배정된 객실 (reserveCheck.jsp)
		res.setRoomType(room.getRoomType());   // 객실 이름도 예약에 같이 저장
		res.setRoomNo(room.getRoomNo());
		res.setCheckIn(checkIn);
		res.setCheckOut(checkOut);
		res.setGuests(guests);
		res.setChildren(children);              // 그중 어린이 수 (reserveCheck.jsp)
		res.setTotalPrice(payTotal);
		res.setBreakfastCount(breakfastCount);   // 조식 옵션 (reserveCheck.jsp 에서 검사·계산한 값)
		res.setBreakfastPrice(breakfastTotal);
		res.setCouponCode(coupon == null ? null : coupon.getCouponCode());
		res.setPayMethod(payMethod);
		res.setPayDetail(payDetail);
		// 요청사항 : 비어 있으면 null 로 저장 (화면에서 "요청사항 없음" 판단이 쉽게)
		String requestNote = request.getParameter("requestNote");
		if (requestNote != null && requestNote.trim().length() > 500) {
			requestNote = requestNote.trim().substring(0, 500);
		}
		res.setRequestNote(requestNote == null || requestNote.trim().equals("") ? null : requestNote.trim());
		res.setGuestName(guestName);
		res.setGuestPhone(guestPhone);
		boolean saveGuest = "1".equals(request.getParameter("saveGuest"));
		int usedMcId = coupon == null ? 0 : coupon.getMcId();

		if ("계좌이체".equals(payMethod)) {
			// ④-1 계좌이체 : 바로 저장 (예약 + 객실 예약 수 + 쿠폰 사용 + 투숙객 저장, ReservationDao.book)
			int newResId = 0;
			Connection conn = ConnectionProvider.getConnection();
			try {
				newResId = new ReservationDao().book(conn, res, usedMcId, saveGuest);
			} finally {
				JdbcUtil.close(conn);
			}
			// 예약 확인서로 (done=1 이면 "예약이 완료되었습니다" 문구를 같이 보여줌)
			response.sendRedirect("resDetail.jsp?resId=" + newResId + "&done=1");
			return;
		}

		// ④-2 일반결제 / 간편결제 : 결제 대기 주문을 세션에 넣고 토스페이먼츠 결제창으로
		PendingOrder order = new PendingOrder();
		order.setUserId(loginId);
		order.setRes(res);
		order.setAmount(payTotal);
		order.setOrderName(room.getRoomType() + " " + nights + "박");
		order.setMcId(usedMcId);
		order.setSaveGuest(saveGuest);
		if (payCard != null) {
			order.setCardCompanyCode(PayCard.tossCodeOf(payCard.getCardCompany()));
			order.setCardLabel(payCard.getLabel());
		}
		// 결제창을 닫으면 돌아갈 결제 화면 (고른 옵션·쿠폰 유지)
		order.setBackQuery("roomType=" + java.net.URLEncoder.encode(room.getRoomType(), "UTF-8")
				+ "&checkIn=" + checkIn + "&checkOut=" + checkOut + "&guests=" + guests + "&children=" + children
				+ "&viewType=" + java.net.URLEncoder.encode(viewType, "UTF-8") + "&breakfast=" + (breakfastOn ? "1" : "0")
				+ (usedMcId == 0 ? "" : "&mcId=" + usedMcId));
		session.setAttribute(PendingOrder.SESSION_PREFIX + order.getOrderId(), order);
		response.sendRedirect(request.getContextPath() + "/pg/checkout.jsp?orderId=" + order.getOrderId());
		return;
	}
%>
<script>
	alert("<%= error %>");
	history.go(-1);
</script>
