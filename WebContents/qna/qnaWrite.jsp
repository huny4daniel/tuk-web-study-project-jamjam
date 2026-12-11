<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*,my.util.*,my.dao.*,my.model.*" %>
<%@ include file="/inc/loginCheck.jsp" %>
<% request.setCharacterEncoding("utf-8"); %>
<jsp:useBean id="qna" class="my.model.Qna"/>
<jsp:setProperty name="qna" property="*"/>
<%
	// 빈 칸이면 돌려보냄 (화면에서 막아도 서버에서 한 번 더)
	if (qna.getTitle() == null || qna.getTitle().trim().equals("") || qna.getContent() == null || qna.getContent().trim().equals("")) {
%>
		<script>
			alert("제목과 내용을 입력하세요.");
			history.go(-1);
		</script>
<%
		return;
	}
	qna.setUserId((String) session.getAttribute("LOGIN"));   // 아이디는 세션 값으로
	Connection conn = ConnectionProvider.getConnection();
	try {
		new QnaDao().insert(conn, qna);
	} finally {
		JdbcUtil.close(conn);
	}
%>
<script>
	alert("문의가 등록되었습니다. 답변은 이 화면에서 확인할 수 있습니다.");
	location.href = "qnaList.jsp";
</script>
