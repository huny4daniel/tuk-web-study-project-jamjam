<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*,java.util.*,my.util.*,my.dao.*,my.model.*" %>
<%@ include file="/inc/loginCheck.jsp" %>
<%@ include file="/inc/header.jsp" %>
<%
	Connection conn = ConnectionProvider.getConnection();
	List<Qna> qnaList = null;
	try {
		qnaList = new QnaDao().selectByUser(conn, loginId);
	} finally {
		JdbcUtil.close(conn);
	}
%>
<c:set var="qnaList" value="<%= qnaList %>"/>

<div class="container">
	<h2 class="page-title">1:1 문의</h2>
	<div class="tabs">
		<a href="../mypage/myPage.jsp">예약 · 리뷰</a>
		<a href="../mypage/coupon.jsp">쿠폰함</a>
		<a href="../mypage/guest.jsp">투숙객</a>
		<a href="../mypage/card.jsp">결제수단</a>
		<a class="on" href="qnaList.jsp">1:1 문의</a>
		<a href="../member/memberUpdateForm.jsp">회원 정보 수정</a>
	</div>

	<div class="box">
		<h3>문의하기</h3>
		<%-- 새 문의 --%>
		<form action="qnaWrite.jsp" method="post" onsubmit="return checkForm(this)">
			<p><input type="text" name="title" class="full" placeholder="제목"></p>
			<p><textarea name="content" placeholder="궁금한 점을 남겨 주시면 호텔에서 답변해 드립니다."></textarea></p>
			<input type="submit" class="btn btn-gold" value="문의 등록">
		</form>
	</div>

	<section class="group" style="margin-top:56px;">
		<div class="group-head"><h3>내 문의 내역<span class="count">${qnaList.size()}건</span></h3></div>
		<div class="qna-list">
		<c:if test="${empty qnaList}">
			<p class="muted">문의 내역이 없습니다.</p>
		</c:if>
		<c:forEach var="qna" items="${qnaList}">
			<div class="qna-item">
				<c:if test="${empty qna.answer}"><span class="badge">답변 대기</span></c:if>
				<c:if test="${not empty qna.answer}"><span class="badge badge-green">답변 완료</span></c:if>
				<b><c:out value="${qna.title}"/></b>
				<span class="muted"> · <fmt:formatDate value="${qna.regDate}" pattern="yyyy-MM-dd HH:mm"/></span>
				<div class="pre"><c:out value="${qna.content}"/></div>
				<%-- 답변 달렸으면 밑에 보여줌 --%>
				<c:if test="${not empty qna.answer}">
					<div class="answer">
						<b>호텔 답변</b> <span class="muted"><fmt:formatDate value="${qna.answerDate}" pattern="yyyy-MM-dd HH:mm"/></span>
						<div class="pre"><c:out value="${qna.answer}"/></div>
					</div>
				</c:if>
			</div>
		</c:forEach>
		</div>
	</section>
</div>
<script>
	function checkForm(f) {
		if (f.title.value.trim() == "" || f.content.value.trim() == "") {
			alert("제목과 내용을 입력하세요.");
			return false;
		}
		return true;
	}
</script>
<%@ include file="/inc/footer.jsp" %>
