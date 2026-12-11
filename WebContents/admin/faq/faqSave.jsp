<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*,my.util.*,my.dao.*,my.model.*" %>
<%@ include file="/inc/adminCheck.jsp" %>
<% request.setCharacterEncoding("utf-8"); %>
<%-- 폼 값을 Faq 에 자동으로 담기 --%>
<jsp:useBean id="faq" class="my.model.Faq"/>
<jsp:setProperty name="faq" property="*"/>
<%
	Connection conn = ConnectionProvider.getConnection();
	try {
		FaqDao dao = new FaqDao();
		if (faq.getFaqId() == 0) {   // faqId 없으면 새 글
			dao.insert(conn, faq);
		} else {
			dao.update(conn, faq);
		}
	} finally {
		JdbcUtil.close(conn);
	}
%>
<script>
	alert("저장되었습니다.");
	location.href = "faqList.jsp";
</script>
