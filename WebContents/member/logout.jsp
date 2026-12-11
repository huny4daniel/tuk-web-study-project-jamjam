<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%
	session.invalidate();   // 세션 통째로 비우기
	response.sendRedirect("../index.jsp");
%>
