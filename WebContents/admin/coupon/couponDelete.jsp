<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*,my.util.*,my.dao.*" %>
<%@ include file="/inc/adminCheck.jsp" %>
<%
	Connection conn = ConnectionProvider.getConnection();
	try {
		// 원본만 지움 (회원이 이미 받은 쿠폰은 남음)
		new CouponDao().deleteByCode(conn, request.getParameter("couponCode"));
	} finally {
		JdbcUtil.close(conn);
	}
	response.sendRedirect("couponList.jsp");
%>
