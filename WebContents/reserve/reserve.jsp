<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*,my.util.*,my.dao.*,my.model.*,my.pg.*" %>
<%@ include file="/inc/loginCheck.jsp" %>
<% request.setCharacterEncoding("utf-8"); %>
<%@ include file="/inc/reserveCheck.jsp" %>   <%-- 결제 화면이랑 같은 검사·금액 계산 --%>
<%
	String loginId = (String) session.getAttribute("LOGIN");
	String payMethod = request.getParameter("payMethod");
	String error = checkError;

	if (error == null && !"1".equals(request.getParameter("agree"))) {   // 취소 규정 동의
		error = "취소 규정을 확인하고 결제에 동의해 주세요.";
	}
	// 화면에서 본 금액이랑 지금 다시 계산한 금액이 다르면 멈춤
	if (error == null && !String.valueOf(payTotal).equals(request.getParameter("expectTotal"))) {
		error = "그 사이 남은 객실이 바뀌어 결제 금액이 달라졌습니다. 결제 화면을 새로 고쳐 금액을 다시 확인해 주세요.";
	}

	String payDetail = null;
	PayCard payCard = null;
	// 결제 방법별 결제 정보
	if ("간편결제".equals(payMethod)) {
		String cardIdStr = request.getParameter("cardId");
		if (cardIdStr != null && !cardIdStr.equals("")) {
			Connection cardConn = ConnectionProvider.getConnection();
			try {
				payCard = new PayCardDao().selectMine(cardConn, Integer.parseInt(cardIdStr), loginId);   // 내 카드인지까지 확인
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
			payDetail = payCard.getLabel() + " / 일시불";
		}
	} else if ("일반결제".equals(payMethod)) {
		payDetail = "카드";
	} else if ("계좌이체".equals(payMethod)) {
		payDetail = "입금자 " + request.getParameter("depositor") + " · 잠잠은행 000-0000-0000";
	} else if (error == null) {
		error = "결제 방법을 선택해 주세요.";
	}

	String guestName = request.getParameter("guestName") == null ? "" : request.getParameter("guestName").trim();
	String guestPhone = request.getParameter("guestPhone") == null ? "" : request.getParameter("guestPhone").trim();
	if (error == null && (guestName.equals("") || guestPhone.equals(""))) {
		error = "투숙객 이름과 연락처를 입력해 주세요.";
	}
	if (guestName.length() > 50) guestName = guestName.substring(0, 50);   // DB 칸 길이 넘지 않게
	if (guestPhone.length() > 20) guestPhone = guestPhone.substring(0, 20);

	if (error == null) {
		// 예약 정보 담기 (객실 이름도 같이 저장해서 join 없이 보여줌)
		Reservation res = new Reservation();
		res.setUserId(loginId);
		res.setRoomId(room.getRoomId());
		res.setRoomType(room.getRoomType());
		res.setRoomNo(room.getRoomNo());
		res.setCheckIn(checkIn);
		res.setCheckOut(checkOut);
		res.setGuests(guests);
		res.setChildren(children);
		res.setTotalPrice(payTotal);
		res.setBreakfastCount(breakfastCount);
		res.setBreakfastPrice(breakfastTotal);
		res.setCouponCode(coupon == null ? null : coupon.getCouponCode());
		res.setPayMethod(payMethod);
		res.setPayDetail(payDetail);
		String requestNote = request.getParameter("requestNote");
		if (requestNote != null && requestNote.trim().length() > 500) {
			requestNote = requestNote.trim().substring(0, 500);
		}
		res.setRequestNote(requestNote == null || requestNote.trim().equals("") ? null : requestNote.trim());
		res.setGuestName(guestName);
		res.setGuestPhone(guestPhone);
		boolean saveGuest = "1".equals(request.getParameter("saveGuest"));
		int usedMcId = coupon == null ? 0 : coupon.getMcId();

		// 계좌이체, 간편결제는 바로 예약 저장
		if ("계좌이체".equals(payMethod) || "간편결제".equals(payMethod)) {
			int newResId = 0;
			Connection conn = ConnectionProvider.getConnection();
			try {
				newResId = new ReservationDao().book(conn, res, usedMcId, saveGuest);   // 남은 방은 위 reserveCheck 에서 확인함
			} finally {
				JdbcUtil.close(conn);
			}
			response.sendRedirect("resDetail.jsp?resId=" + newResId + "&done=1");
			return;
		}

		// 일반결제는 세션에 주문 넣어두고 토스 결제창으로 (승인 나야 저장)
		PendingOrder order = new PendingOrder();
		order.setUserId(loginId);
		order.setRes(res);
		order.setAmount(payTotal);
		order.setOrderName(room.getRoomType() + " " + nights + "박");
		order.setMcId(usedMcId);
		order.setSaveGuest(saveGuest);
		order.setBackQuery("roomType=" + java.net.URLEncoder.encode(room.getRoomType(), "UTF-8")   // 결제 화면으로 돌아갈 때 쓸 주소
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
