<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*,my.util.*,my.dao.*" %>
<%@ include file="/inc/adminCheck.jsp" %>
<%
	int roomId = Integer.parseInt(request.getParameter("roomId"));
	String msg;
	Connection conn = ConnectionProvider.getConnection();
	try {
		// 앞으로 묵을 예약 있으면 못 지움
		if (new ReservationDao().countActiveByRoom(conn, roomId) > 0) {
			msg = "투숙 예정인 예약이 남아 있어 삭제할 수 없습니다. 예약을 먼저 처리하세요.";
		} else {
			new RoomDao().deleteById(conn, roomId);
			msg = "삭제되었습니다.";
		}
	} finally {
		JdbcUtil.close(conn);
	}
%>
<script>
	alert("<%= msg %>");
	location.href = "roomList.jsp";
</script>
