<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*,my.util.*,my.dao.*" %>
<%@ include file="/inc/loginCheck.jsp" %>
<%
	Connection conn = ConnectionProvider.getConnection();
	try {
		// 내 투숙객만 지워지게 아이디도 같이 넘김
		new GuestDao().delete(conn, Integer.parseInt(request.getParameter("guestId")), (String) session.getAttribute("LOGIN"));
	} finally {
		JdbcUtil.close(conn);
	}
	response.sendRedirect("guest.jsp");
%>
