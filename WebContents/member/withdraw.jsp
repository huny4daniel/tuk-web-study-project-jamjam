<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*,my.util.*,my.dao.*,my.model.*" %>
<%@ include file="/inc/loginCheck.jsp" %>
<%
	request.setCharacterEncoding("utf-8");
	String loginId = (String) session.getAttribute("LOGIN");
	String password = request.getParameter("password");
	String error = null;

	Connection conn = ConnectionProvider.getConnection();
	try {
		MemberDao memberDao = new MemberDao();
		if (memberDao.login(conn, loginId, password) == null) {   // 비번 다시 확인
			error = "비밀번호가 틀렸습니다.";
		} else if (!"1".equals(request.getParameter("agree"))) {
			error = "탈퇴 안내를 확인하고 동의해 주세요.";
		} else if (new ReservationDao().countActiveByUser(conn, loginId) > 0) {   // 앞으로 묵을 예약 있으면 탈퇴 안 됨
			error = "이용 예정인 예약이 있어 탈퇴할 수 없습니다. 예약을 먼저 취소해 주세요.";
		} else {
			memberDao.delete(conn, loginId);
			// 투숙객, 카드도 같이 지움 (예약·리뷰 기록은 남김)
			new GuestDao().deleteByUser(conn, loginId);
			new PayCardDao().deleteByUser(conn, loginId);
		}
	} finally {
		JdbcUtil.close(conn);
	}

	if (error == null) {
		session.invalidate();   // 로그아웃
	}
%>
<script>
<% if (error == null) { %>
	alert("탈퇴가 완료되었습니다. 그동안 호텔 잠잠을 이용해 주셔서 감사합니다.");
	location.href = "../index.jsp";
<% } else { %>
	alert("<%= error %>");
	history.go(-1);
<% } %>
</script>
