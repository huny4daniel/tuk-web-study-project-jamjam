<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*,my.util.*,my.dao.*,my.model.*" %>
<% request.setCharacterEncoding("utf-8"); %>
<jsp:useBean id="member" class="my.model.Member"/>
<%-- 폼 값 Member 에 자동으로 담기 --%>
<jsp:setProperty name="member" property="*"/>
<%
	Connection conn = ConnectionProvider.getConnection();
	try {
		MemberDao dao = new MemberDao();
		if (dao.idCheck(conn, member.getUserId())) {   // 중복 아이디
%>
			<script>
				alert("이미 사용 중인 아이디입니다.");
				history.go(-1);
			</script>
<%
		} else {
			dao.insert(conn, member);
			// 가입 축하 쿠폰 자동 지급
			MemberCouponDao mcDao = new MemberCouponDao();
			for (Coupon c : new CouponDao().selectByIssueType(conn, "가입축하")) {
				mcDao.issue(conn, member.getUserId(), c);
			}
%>
			<script>
				alert("회원가입이 완료되었습니다. 가입 축하 쿠폰이 쿠폰함에 들어 있습니다. 로그인해 주세요.");
				location.href = "loginForm.jsp";
			</script>
<%
		}
	} finally {
		JdbcUtil.close(conn);
	}
%>
