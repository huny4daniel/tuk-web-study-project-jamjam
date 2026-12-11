<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*,my.util.*,my.dao.*,my.model.*" %>
<%@ include file="/inc/loginCheck.jsp" %>
<%
	String loginId = (String) session.getAttribute("LOGIN");
	String couponCode = request.getParameter("couponCode");
	String msg = "쿠폰을 받았습니다. 결제 화면에서 쓸 수 있습니다.";

	Connection conn = ConnectionProvider.getConnection();
	try {
		Coupon coupon = null;
		// 다운로드 쿠폰 중에 있는 번호인지 확인
		for (Coupon c : new CouponDao().selectByIssueType(conn, "다운로드")) {
			if (c.getCouponCode().equals(couponCode)) {
				coupon = c;
			}
		}
		if (coupon == null) {
			msg = "받을 수 없는 쿠폰입니다.";
		} else if (!new MemberCouponDao().issue(conn, loginId, coupon)) {   // 이미 있으면 false
			msg = "이미 받은 쿠폰입니다.";
		}
	} finally {
		JdbcUtil.close(conn);
	}
%>
<script>
	alert("<%= msg %>");
	location.href = "coupon.jsp";
</script>
