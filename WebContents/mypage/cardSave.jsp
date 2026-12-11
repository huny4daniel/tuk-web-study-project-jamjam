<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*,java.util.*,my.util.*,my.dao.*,my.model.*" %>
<%@ include file="/inc/loginCheck.jsp" %>
<%
	request.setCharacterEncoding("utf-8");
	String loginId = (String) session.getAttribute("LOGIN");
	String company = request.getParameter("cardCompany");
	String last4 = request.getParameter("last4");
	String cardName = request.getParameter("cardName") == null ? "" : request.getParameter("cardName").trim();
	if (cardName.length() > 30) cardName = cardName.substring(0, 30);
	String msg = "카드를 등록했습니다.";
	// 결제 화면에서 왔으면 돌아갈 주소. 이상한 글자 있으면 무시
	String back = request.getParameter("back");
	if (back == null || !back.matches("[A-Za-z0-9%=&._+-]{1,500}")) {
		back = null;
	}
	boolean saved = false;

	Connection conn = ConnectionProvider.getConnection();
	try {
		PayCardDao dao = new PayCardDao();
		List<PayCard> cardList = dao.selectByUser(conn, loginId);
		boolean exists = false;
		// 같은 카드 이미 있는지
		for (PayCard c : cardList) {
			if (c.getCardCompany().equals(company) && c.getLast4().equals(last4)) exists = true;
		}

		if (!PayCard.isCompany(company)) {
			msg = "카드사를 선택하세요.";
		} else if (!PayCard.isLast4(last4)) {
			msg = "카드번호 끝 4자리를 숫자로 입력하세요.";
		} else if (exists) {
			msg = "이미 등록한 카드입니다.";
		} else if (cardList.size() >= 5) {
			msg = "카드는 5장까지 등록할 수 있습니다.";
		} else {
			PayCard card = new PayCard();
			card.setUserId(loginId);
			card.setCardCompany(company);
			card.setCardName(cardName.equals("") ? company : cardName);
			card.setLast4(last4);
			card.setDefaultCard(cardList.size() == 0);   // 첫 카드면 기본 카드로
			dao.insert(conn, card);
			saved = true;
		}
	} finally {
		JdbcUtil.close(conn);
	}
	String next = "card.jsp" + (back != null ? "?back=" + java.net.URLEncoder.encode(back, "UTF-8") : "");
	// 결제 화면에서 등록하러 왔으면 다시 결제 화면으로
	if (saved && back != null) {
		next = request.getContextPath() + "/reserve/payForm.jsp?" + back;
	}
%>
<script>
	alert("<%= msg %>");
	location.href = "<%= next %>";
</script>
