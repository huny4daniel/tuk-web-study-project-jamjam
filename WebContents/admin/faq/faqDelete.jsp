<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*,my.util.*,my.dao.*" %>
<%@ include file="/inc/adminCheck.jsp" %>
<%
	Connection conn = ConnectionProvider.getConnection();
	try {
		// FAQ 삭제
		new FaqDao().deleteById(conn, Integer.parseInt(request.getParameter("faqId")));
	} finally {
		JdbcUtil.close(conn);
	}
	response.sendRedirect("faqList.jsp");
%>
