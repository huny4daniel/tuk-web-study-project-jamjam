<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ include file="/inc/header.jsp" %>
<%-- 결제 실패/취소했을 때 보여주는 화면 (PaymentServlet 이 forward) --%>
<div class="container narrow">
	<span class="eyebrow">PAYMENT</span>
	<h2 class="page-title">결제가 완료되지 않았습니다</h2>
	<div class="box">
		<p><c:out value="${message}"/></p>
		<p>
			<c:if test="${not empty backUrl}">
				<a class="btn btn-gold" href="<c:out value='${backUrl}'/>">결제 화면으로 돌아가기</a>
			</c:if>
			<a class="btn btn-line" href="<%= ctx %>/room/roomList.jsp">객실 다시 고르기</a>
		</p>
	</div>
</div>
<%@ include file="/inc/footer.jsp" %>
