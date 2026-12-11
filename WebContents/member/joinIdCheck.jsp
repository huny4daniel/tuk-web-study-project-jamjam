<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*,my.util.*,my.dao.*" %>
<%@ taglib prefix="c" uri="http://java.sun.com/jsp/jstl/core" %>
<%
	request.setCharacterEncoding("utf-8");
	String userId = request.getParameter("userId");
	boolean exist = false;

	Connection conn = ConnectionProvider.getConnection();
	try {
		MemberDao dao = new MemberDao();
		exist = dao.idCheck(conn, userId);   // 있으면 true
	} finally {
		JdbcUtil.close(conn);
	}
%>
<!DOCTYPE html>
<html>
<head>
<meta charset="UTF-8">
<title>아이디 중복확인</title>
<link href="../css/style.css" rel="stylesheet" type="text/css">
</head>
<body style="padding:25px; text-align:center;">
	<%-- 회원가입 화면에서 띄우는 작은 창 --%>
	<% if (exist) { %>
		<p><b><c:out value="${param.userId}"/></b> 은(는) 이미 사용 중인 아이디입니다.</p>
		<form action="joinIdCheck.jsp" method="get">
			<input type="text" name="userId">
			<input type="submit" class="btn" value="다시 확인">
		</form>
	<% } else { %>
		<p><b id="okId"><c:out value="${param.userId}"/></b> 은(는) 사용할 수 있는 아이디입니다.</p>
		<input type="button" class="btn btn-gold" value="이 아이디 사용하기" onclick="useId()">
	<% } %>
	<script>
		function useId() {
			opener.document.fr.userId.value = document.getElementById("okId").textContent;   // 부모 창 아이디 칸에 넣기
			window.close();
		}
	</script>
</body>
</html>
