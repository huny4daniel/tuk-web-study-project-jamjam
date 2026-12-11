<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="my.pg.*" %>
<%@ include file="/inc/loginCheck.jsp" %>
<%@ include file="/inc/header.jsp" %>
<%
	// 세션에 있는 내 결제 대기 주문
	Object o = session.getAttribute(PendingOrder.SESSION_PREFIX + request.getParameter("orderId"));
	PendingOrder order = (o instanceof PendingOrder && loginId.equals(((PendingOrder) o).getUserId())) ? (PendingOrder) o : null;
	if (order == null || order.getResId() > 0) {   // 없거나 이미 끝난 주문
%>
		<script>
			alert("결제 정보를 찾을 수 없습니다. 결제 화면에서 다시 시도해 주세요.");
			location.href = "<%= ctx %>/room/roomList.jsp";
		</script>
<%
		return;
	}
%>
<c:set var="order" value="<%= order %>"/>
<c:set var="clientKey" value="<%= PaymentServlet.CLIENT_KEY %>"/>   <%-- 결제창 여는 키 (공개돼도 됨) --%>
<div class="container narrow">
	<span class="eyebrow">PAYMENT</span>
	<h2 class="page-title">카드 결제</h2>
	<p class="page-sub">결제창에서 카드 정보를 입력하면 결제가 완료되고 예약이 확정됩니다.</p>

	<div class="box">
		<table class="sum">
			<tr><td>상품</td><td><c:out value="${order.orderName}"/></td></tr>
			<tr><td>결제 방법</td><td><c:out value="${order.res.payMethod}"/></td></tr>
			<tr class="total"><td>결제 금액</td><td><fmt:formatNumber value="${order.amount}" pattern="#,###"/>원</td></tr>
		</table>
		<p id="payNotice" class="muted" role="status"></p>
		<%-- 결제 정보는 data- 속성으로 스크립트에 넘김 --%>
		<button type="button" id="payOpen" class="btn btn-gold btn-block"
				data-key="<c:out value='${clientKey}'/>" data-order="<c:out value='${order.orderId}'/>"
				data-amount="${order.amount}" data-name="<c:out value='${order.orderName}'/>">결제창 열기</button>
		<p style="margin-top:12px;"><a class="muted" href="<%= ctx %>/reserve/payForm.jsp?<c:out value='${order.backQuery}'/>">← 결제 화면으로 돌아가기</a></p>
		<p class="muted">※ 토스페이먼츠 테스트 결제입니다. 실제로 돈이 빠져나가지 않습니다.</p>
	</div>
</div>

<script src="https://js.tosspayments.com/v2/standard"></script>   <%-- 토스 결제창 SDK (수업 예제와 같은 v2) --%>
<script>
	const payBtn = document.getElementById("payOpen");
	const EN = ${sessionScope.LANG == 'en'};

	async function openPayWindow() {
		const d = payBtn.dataset;
		payBtn.disabled = true;   // 두 번 눌리지 않게
		document.getElementById("payNotice").textContent = "";
		try {
			const toss = TossPayments(d.key);
			const payment = toss.payment({ customerKey: TossPayments.ANONYMOUS });
			// 결제창 띄우기. 끝나면 successUrl / failUrl 로 이동함
			await payment.requestPayment({
				method: "CARD",
				amount: { currency: "KRW", value: Number(d.amount) },
				orderId: d.order,
				orderName: d.name,
				successUrl: new URL("<%= ctx %>/pg/success", location.href).href,   // 성공하면 PaymentServlet 으로
				failUrl: new URL("<%= ctx %>/pg/fail", location.href).href
			});
		} catch (error) {
			const canceled = error.code == "USER_CANCEL";   // 사용자가 창 닫은 경우
			document.getElementById("payNotice").textContent = canceled
					? (EN ? "Payment was canceled. Press the button to open the payment window again." : "결제를 취소했습니다. 버튼을 누르면 결제창을 다시 엽니다.")
					: (EN ? "Could not open the payment window. " : "결제창을 열 수 없습니다. ") + (error.message || "");
		} finally {
			payBtn.disabled = false;
		}
	}

	payBtn.onclick = openPayWindow;
	openPayWindow();   // 들어오자마자 바로 결제창
</script>
<%@ include file="/inc/footer.jsp" %>
