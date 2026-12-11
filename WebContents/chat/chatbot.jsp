<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*,java.util.*,my.util.*,my.model.*,my.ai.*" %>
<%
	request.setCharacterEncoding("utf-8");

	// 대화 내용은 세션에 저장
	List<ChatMessage> chat = (List<ChatMessage>) session.getAttribute("CHAT");
	if (chat == null || request.getParameter("reset") != null) {
		chat = new ArrayList<ChatMessage>();
		chat.add(new ChatMessage("bot", "안녕하세요, 호텔 잠잠 AI 상담입니다. 객실, 요금, 체크인 시간, 오시는 길 등 궁금한 점을 물어보세요."));
		session.setAttribute("CHAT", chat);
	}

	String question = request.getParameter("question");
	// 질문 보냈을 때
	if ("POST".equals(request.getMethod()) && question != null && !question.trim().equals("")) {
		question = question.trim();
		if (question.length() > 500) {
			question = question.substring(0, 500);
		}
		String answer;
		String role = "bot";
		Connection conn = ConnectionProvider.getConnection();
		try {
			answer = new HotelChatbot().ask(conn, chat, question, "en".equals(session.getAttribute("LANG")));   // DB 객실 정보 같이 넘겨서 답변
		} catch (Exception e) {   // Ollama 꺼져 있을 때
			application.log("챗봇 응답 실패", e);
			role = "error";
			answer = "죄송합니다. 지금은 AI 상담 서버에 연결할 수 없습니다.\n"
					+ "급한 문의는 [1:1 문의] 메뉴나 대표전화 031-000-0000 으로 연락해 주세요.";
		} finally {
			JdbcUtil.close(conn);
		}
		chat.add(new ChatMessage("user", question));
		chat.add(new ChatMessage(role, answer));
		response.sendRedirect("chatbot.jsp#end");   // 새로고침해도 다시 안 보내지게 리다이렉트
		return;
	}
%>
<%@ include file="/inc/header.jsp" %>
<c:set var="chat" value="<%= chat %>"/>

<div class="container">
	<div class="chat-wrap">
		<div class="chat-head">
			<div>
				<span class="eyebrow">AI CONCIERGE</span>
				<h2 class="page-title">AI 상담</h2>
			</div>
			<a class="muted" href="chatbot.jsp?reset=1" onclick="return confirm('대화 내용을 지울까요?')">대화 지우기</a>
		</div>

		<div class="chat-box">
			<c:forEach var="msg" items="${chat}">
				<div class="msg ${msg.user ? 'me' : 'bot'}"><div class="bubble pre"><c:out value="${msg.text}"/></div></div>
			</c:forEach>
			<div id="end"></div>
		</div>

		<%-- 자주 묻는 질문 버튼 --%>
		<div class="chips">
			<button type="button" onclick="ask(this)">체크인, 체크아웃 시간이 언제인가요?</button>
			<button type="button" onclick="ask(this)">4명이 묵을 수 있는 객실을 추천해 주세요.</button>
			<button type="button" onclick="ask(this)">바다가 보이는 객실은 어떤 게 있나요?</button>
			<button type="button" onclick="ask(this)">객실에서 흡연할 수 있나요?</button>
			<button type="button" onclick="ask(this)">주차가 가능한가요?</button>
		</div>

		<form name="cf" class="chat-form" method="post" action="chatbot.jsp" onsubmit="return send(this)">
			<input type="hidden" name="question">
			<textarea name="input" rows="2" maxlength="500" placeholder="궁금한 점을 입력하세요 (Enter 전송, Shift+Enter 줄바꿈)"
				onkeydown="if (event.key == 'Enter' && !event.shiftKey) { event.preventDefault(); if (send(this.form)) this.form.submit(); }"></textarea>   <%-- Enter 는 전송, Shift+Enter 는 줄바꿈 --%>
			<input type="submit" id="sendBtn" class="btn btn-gold" value="보내기">
		</form>
		<p class="muted">AI 답변은 참고용입니다. 정확한 예약 가능 여부와 금액은 객실 예약 화면에서 확인해 주세요.</p>
	</div>
</div>

<script>
	// 버튼 글자 그대로 질문
	function ask(btn) {
		var f = document.cf;
		f.input.value = btn.textContent;
		if (send(f)) {
			f.submit();
		}
	}

	// 말풍선 하나 추가
	function addBubble(who, text) {
		var msg = document.createElement("div");
		msg.className = "msg " + who;
		var bubble = document.createElement("div");
		bubble.className = "bubble pre";
		bubble.textContent = text;
		msg.appendChild(bubble);
		box.appendChild(msg);
		box.scrollTop = box.scrollHeight;
		return bubble;
	}

	// 보내자마자 내 말풍선 + "답변 생성 중" 띄우고 버튼 막기
	function send(f) {
		var text = f.input.value.trim();
		if (text == "" || f.question.value != "") return false;   // 두 번 전송 막기
		f.question.value = text;
		f.input.value = "";
		addBubble("me", text);
		addBubble("bot", "${sessionScope.LANG == 'en' ? 'Writing an answer' : '답변 생성 중'}").className += " typing";
		document.getElementById("sendBtn").disabled = true;
		var chips = document.querySelectorAll(".chips button");
		for (var i = 0; i < chips.length; i++) {
			chips[i].disabled = true;
		}
		return true;
	}
	// 맨 아래로 스크롤
	var box = document.querySelector(".chat-box");
	box.scrollTop = box.scrollHeight;

	// 뒤로가기로 돌아왔을 때 "생성 중" 남아있지 않게
	window.onpageshow = function (e) {
		if (e.persisted) {
			location.reload();
		}
	};
</script>
<%@ include file="/inc/footer.jsp" %>
