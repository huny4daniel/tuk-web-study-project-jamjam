<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*,my.util.*,my.dao.*,my.model.*" %>
<%@ include file="/inc/loginCheck.jsp" %>
<% request.setCharacterEncoding("utf-8"); %>
<jsp:useBean id="member" class="my.model.Member"/>
<jsp:setProperty name="member" property="*"/>
<%
	member.setUserId((String) session.getAttribute("LOGIN"));   // 다른 사람 정보 못 바꾸게 세션 아이디로

	if (member.getPassword() == null || member.getPassword().equals("") || member.getName() == null || member.getName().trim().equals("")) {
%>
		<script>
			alert("비밀번호와 이름은 꼭 입력해야 합니다.");
			history.go(-1);
		</script>
<%
		return;
	}

	Connection conn = ConnectionProvider.getConnection();
	try {
		new MemberDao().update(conn, member);
	} finally {
		JdbcUtil.close(conn);
	}
	session.setAttribute("NAME", member.getName());   // 헤더에 보이는 이름도 바꿔줌
%>
<script>
	alert("회원 정보가 수정되었습니다.");
	location.href = "../mypage/myPage.jsp";
</script>
