<%@ page pageEncoding="UTF-8" %>
<%
	// admin 아니면 관리자 페이지 못 들어옴
	if (!"admin".equals(session.getAttribute("LOGIN"))) {
		response.sendRedirect(request.getContextPath() + "/member/loginForm.jsp");
		return;
	}
%>
