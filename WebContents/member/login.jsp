<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*,my.util.*,my.dao.*,my.model.*" %>
<%
	request.setCharacterEncoding("utf-8");
	String userId = request.getParameter("userId");
	String password = request.getParameter("password");

	Connection conn = ConnectionProvider.getConnection();
	Member member = null;
	try {
		MemberDao dao = new MemberDao();
		member = dao.login(conn, userId, password);
	} finally {
		JdbcUtil.close(conn);
	}

	// 로그인 성공 → 세션에 아이디 저장 (수업 방식)
	if (member != null) {
		session.setAttribute("LOGIN", member.getUserId());
		session.setAttribute("NAME", member.getName());

		if (member.getUserId().equals("admin")) {   // 관리자는 대시보드로
			response.sendRedirect("../admin/index.jsp");
		} else {
			response.sendRedirect("../index.jsp");
		}
		return;
	}
%>
<script>
	alert("아이디 또는 비밀번호가 틀렸습니다.");
	history.go(-1);
</script>
