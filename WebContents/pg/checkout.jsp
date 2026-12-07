<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="my.pg.*" %>
<%@ include file="/inc/loginCheck.jsp" %>
<%@ include file="/inc/header.jsp" %>
<%--
	토스페이먼츠 결제창 열기 (reserve/reserve.jsp 에서 검사를 마친 뒤 넘어옴)
	주소 : pg/checkout.jsp?orderId=... (주문 내용은 세션의 결제 대기 주문 PendingOrder 에 있음)
	페이지가 열리면 결제창을 바로 띄운다. 카드 정보는 이 결제창(토스페이먼츠)에서만 입력한다.
	  일반결제 : 카드 결제창 (카드사를 결제창에서 고름)
	  간편결제 : 마이페이지에 등록한 카드의 카드사 결제창을 바로 연다 (flowMode DIRECT + cardCompany 코드)
	인증이 끝나면 토스페이먼츠가 /pg/success (승인 → 예약 저장) 또는 /pg/fail 로 보낸다 (my.pg.PaymentServlet)
	※ 결제창 SDK 는 수업 범위 밖의 자바스크립트(Promise)지만, PG 연동에 꼭 필요해서 쓴다.
--%>
<%
	Object o = session.getAttribute(PendingOrder.SESSION_PREFIX + request.getParameter("orderId"));
	PendingOrder order = (o instanceof PendingOrder && loginId.equals(((PendingOrder) o).getUserId())) ? (PendingOrder) o : null;
	if (order == null || order.getResId() > 0) {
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
<c:set var="clientKey" value="<%= PaymentServlet.CLIENT_KEY %>"/>
<div class="container narrow">
	<span class="eyebrow">PAYMENT</span>
	<h2 class="page-title">카드 결제</h2>
	<p class="page-sub">결제창에서 카드 정보를 입력하면 결제가 완료되고 예약이 확정됩니다.</p>

	<div class="box">
		<table class="sum">
			<tr><td>상품</td><td><c:out value="${order.orderName}"/></td></tr>
			<tr><td>결제 방법</td><td><c:out value="${order.res.payMethod}"/><c:if test="${not empty order.cardLabel}"> · <c:out value="${order.cardLabel}"/></c:if></td></tr>
			<tr class="total"><td>결제 금액</td><td><fmt:formatNumber value="${order.amount}" pattern="#,###"/>원</td></tr>
		</table>
		<p id="payNotice" class="muted" role="status"></p>
		<button type="button" id="payOpen" class="btn btn-gold btn-block"
				data-key="<c:out value='${clientKey}'/>" data-order="<c:out value='${order.orderId}'/>"
				data-amount="${order.amount}" data-name="<c:out value='${order.orderName}'/>"
				data-card="<c:out value='${order.cardCompanyCode}'/>">결제창 열기</button>
		<p style="margin-top:12px;"><a class="muted" href="<%= ctx %>/reserve/payForm.jsp?<c:out value='${order.backQuery}'/>">← 결제 화면으로 돌아가기</a></p>
		<p class="muted">※ 토스페이먼츠 테스트 결제입니다. 실제로 돈이 빠져나가지 않습니다.</p>
	</div>
</div>

<script src="https://js.tosspayments.com/v2/standard"></script>
<script>
	var payBtn = document.getElementById("payOpen");
	var EN = ${sessionScope.LANG == 'en'};

	function openPayWindow() {
		var d = payBtn.dataset;
		payBtn.disabled = true;
		document.getElementById("payNotice").textContent = "";

		var request = {
			method: "CARD",
			amount: { currency: "KRW", value: Number(d.amount) },
			orderId: d.order,
			orderName: d.name,
			successUrl: new URL("<%= ctx %>/pg/success", location.href).href,
			failUrl: new URL("<%= ctx %>/pg/fail", location.href).href
		};
		// 간편결제 : 등록한 카드의 카드사 결제창을 바로 연다
		if (d.card != "") {
			request.card = { flowMode: "DIRECT", cardCompany: d.card };
		}

		try {
			var payment = TossPayments(d.key).payment({ customerKey: TossPayments.ANONYMOUS });
			payment.requestPayment(request).catch(showError);
		} catch (e) {
			showError(e);
		}
	}

	// 결제창을 닫았거나 열 수 없을 때 : 안내 글을 보여주고 버튼을 다시 누를 수 있게
	function showError(e) {
		var canceled = e && e.code == "USER_CANCEL";
		document.getElementById("payNotice").textContent = canceled
				? (EN ? "Payment was canceled. Press the button to open the payment window again." : "결제를 취소했습니다. 버튼을 누르면 결제창을 다시 엽니다.")
				: (EN ? "Could not open the payment window. " : "결제창을 열 수 없습니다. ") + ((e && e.message) || "");
		payBtn.disabled = false;
	}

	payBtn.onclick = openPayWindow;
	openPayWindow();   // 페이지가 열리면 바로 결제창
</script>
<%@ include file="/inc/footer.jsp" %>
