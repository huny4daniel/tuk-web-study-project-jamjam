<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%
	String lang = request.getParameter("lang");
	session.setAttribute("LANG", "en".equals(lang) ? "en" : "ko");   // en 아니면 다 ko

	// 원래 보던 페이지로 돌아가기
	String back = request.getHeader("Referer");
	String home = request.getContextPath() + "/index.jsp";
	String site = "://" + request.getHeader("Host") + request.getContextPath() + "/";
	// 다른 사이트 주소면 메인으로
	if (back == null || back.indexOf(site) < 0 || back.indexOf(site) > 5 || back.indexOf("/lang/") >= 0) {
		back = home;
	}
	response.sendRedirect(back);
%>
