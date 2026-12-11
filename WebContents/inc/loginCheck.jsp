<%@ page pageEncoding="UTF-8" %>
<%
	// 로그인 안 했으면 로그인 화면으로
	if (session.getAttribute("LOGIN") == null) {
		response.sendRedirect(request.getContextPath() + "/member/loginForm.jsp");
		return;
	}
	// 관리자는 이용자 화면 안 씀
	if ("admin".equals(session.getAttribute("LOGIN"))) {
		response.sendRedirect(request.getContextPath() + "/admin/index.jsp");
		return;
	}
%>
