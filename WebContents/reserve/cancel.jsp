<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*,my.util.*,my.dao.*,my.model.*" %>
<%@ include file="/inc/loginCheck.jsp" %>
<%
	String loginId = (String) session.getAttribute("LOGIN");
	int resId = Integer.parseInt(request.getParameter("resId"));
	String error = null;

	Connection conn = ConnectionProvider.getConnection();
	try {
		ReservationDao dao = new ReservationDao();
		Reservation res = dao.selectById(conn, resId);

		// 내 예약인지 서버에서 다시 확인
		if (res == null || !res.getUserId().equals(loginId)) {
			error = "본인의 예약만 취소할 수 있습니다.";
		} else if (!res.isCancelable()) {   // 체크인 전까지만
			error = "이미 취소되었거나 체크인 날짜가 지난 예약은 취소할 수 없습니다. 호텔로 문의해 주세요.";
		} else {
			// 취소 + 예약 수 -1 + 쿠폰 반환
			dao.updateStatus(conn, resId, "취소");
			new RoomDao().updateResCount(conn, res.getRoomId(), -1);
			new MemberCouponDao().restoreByRes(conn, resId);
		}
	} finally {
		JdbcUtil.close(conn);
	}
%>
<script>
	alert("<%= error == null ? "예약이 취소되었습니다." : error %>");
	location.href = "../mypage/myPage.jsp";
</script>
