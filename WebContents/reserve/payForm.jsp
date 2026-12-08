<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*,java.util.*,my.util.*,my.dao.*,my.model.*" %>
<%@ include file="/inc/loginCheck.jsp" %>
<%@ include file="/inc/header.jsp" %>
<%@ include file="/inc/reserveCheck.jsp" %>
<%--
	결제 상세 화면 (객실 예약 목록에서 객실 유형 선택 → 여기 → [결제하기] → reserve.jsp)
	검사, 객실 배정, 금액 계산은 inc/reserveCheck.jsp 에서 하고, 여기서는 결과를 보여주기만 한다.
	객실 옵션(전망, 조식)을 바꾸면 오른쪽 금액 표를 화면에서 바로 다시 계산한다 (실제 금액은 서버에서 다시 계산해서 비교).
	쿠폰은 쿠폰함(디지털 쿠폰)에서 고른다 : 고르면 같은 주소에 mcId 를 붙여서 다시 여는 방식 (GET) → 금액은 서버에서 다시 계산
	결제 방법 : 일반결제(토스페이먼츠 카드 결제창) / 간편결제(마이페이지에 등록한 카드로 결제창 없이 바로 결제) / 계좌이체
	  카드 정보는 이 화면에서 받지 않고 토스페이먼츠 결제창에서 입력한다 (reserve.jsp → pg/checkout.jsp → my.pg.PaymentServlet)
--%>
<%
	if (checkError != null) {
%>
		<script>
			alert("<%= checkError %>");
			history.go(-1);
		</script>
<%
		return;
	}

	// 예약자 정보 (로그인한 회원)
	Member member = null;
	List<Guest> guestList = null;   // 마이페이지에 등록해 둔 투숙객
	List<PayCard> cardList = null;  // 마이페이지에 등록해 둔 결제수단 (기본 카드가 맨 위)
	Connection conn = ConnectionProvider.getConnection();
	try {
		member = new MemberDao().selectById(conn, loginId);
		guestList = new GuestDao().selectByUser(conn, loginId);
		cardList = new PayCardDao().selectByUser(conn, loginId);
	} finally {
		JdbcUtil.close(conn);
	}

	// ★ 전망 옵션 목록 : 시티뷰 / 파크뷰 / 오션뷰 마다 이 유형에 있는지, 빈 방이 몇 개인지, 1박 추가 요금
	//   이 유형에 없는 전망은 빼고, 빈 방이 없는 전망은 고를 수 없게(disabled) 보여준다
	//   viewJs : 고를 수 있는 전망마다 금액 계산에 필요한 값 (자바스크립트 객체 글자)
	List<Map<String, Object>> viewOptions = new ArrayList<Map<String, Object>>();
	String viewJs = "";
	for (String v : Room.VIEW_TYPES) {
		// 이 유형에 아예 없는 전망은 보여주지 않는다 (있는데 다 찬 전망은 '남은 객실 없음'으로 보여줌)
		if (!type.hasView(v)) {
			continue;
		}
		Map<String, Object> opt = new HashMap<String, Object>();
		Room r = type.freeRoomOf(v);
		opt.put("name", v);
		opt.put("has", type.hasView(v));
		opt.put("free", type.freeCountOf(v));
		opt.put("price", room.viewPriceOf(v));   // 전망이 하나뿐인 유형은 0원
		opt.put("checked", v.equals(viewType));
		viewOptions.add(opt);
		if (r != null) {
			viewJs += "\"" + v + "\": { roomId: " + r.getRoomId() + ", price: " + r.getPrice() + ", rate: " + r.getDiscountRate()
					+ ", sale: " + r.getSalePrice() + ", view: " + r.getViewPrice() + ", extra: " + r.getExtraGuestPrice(guests - children) + " },\n";
		}
	}
%>
<c:set var="type" value="<%= type %>"/>
<c:set var="room" value="<%= room %>"/>
<c:set var="viewOptions" value="<%= viewOptions %>"/>
<c:set var="breakfastOn" value="<%= breakfastOn %>"/>
<c:set var="member" value="<%= member %>"/>
<c:set var="guestList" value="<%= guestList %>"/>
<c:set var="cardList" value="<%= cardList %>"/>
<c:set var="cardFull" value="<%= cardList.size() >= 5 %>"/>   <%-- 카드는 5장까지 (mypage/cardSave.jsp) : 다 찼으면 [카드 등록] 을 보이지 않음 --%>
<c:set var="coupon" value="<%= coupon %>"/>
<c:set var="usableCoupons" value="<%= usableCoupons %>"/>
<c:set var="nights" value="<%= nights %>"/>
<c:set var="roomTotal" value="<%= roomTotal %>"/>
<c:set var="couponDiscount" value="<%= couponDiscount %>"/>
<c:set var="payTotal" value="<%= payTotal %>"/>
<c:set var="breakfastTotal" value="<%= breakfastTotal %>"/>
<c:set var="breakfastPrice" value="<%= Room.BREAKFAST_PRICE %>"/>
<c:set var="extraGuests" value="<%= guests - children - room.getBaseGuests() %>"/>   <%-- 기준 인원을 넘는 성인 수 (어린이는 추가 요금 없음) --%>
<c:set var="adults" value="<%= guests - children %>"/>
<c:set var="children" value="<%= children %>"/>
<c:set var="childBreakfastPrice" value="<%= Room.CHILD_BREAKFAST_PRICE %>"/>
<c:set var="stayQuery" value='<%= "checkIn=" + checkIn + "&checkOut=" + checkOut + "&guests=" + guests + "&children=" + children %>'/>
<c:set var="listUrl" value="${pageContext.request.contextPath}/room/roomList.jsp?${stayQuery}"/>
<c:set var="detailUrl" value="${pageContext.request.contextPath}/room/roomDetail.jsp?roomType=${room.typeParam}&${stayQuery}"/>

<div class="container">
	<p><a class="muted" href="${listUrl}">← 객실 유형 다시 고르기</a></p>
	<span class="eyebrow">CHECKOUT</span>
	<h2 class="page-title">예약 · 결제</h2>
	<p class="page-sub">객실 옵션과 금액을 확인하고 결제 방법을 선택해 주세요.</p>

	<form name="pf" action="reserve.jsp" method="post" onsubmit="return checkPay(this)">
		<input type="hidden" name="roomType" value="<c:out value='${type.roomType}'/>">
		<input type="hidden" name="checkIn" value="<c:out value='${param.checkIn}'/>">
		<input type="hidden" name="checkOut" value="<c:out value='${param.checkOut}'/>">
		<input type="hidden" name="guests" value="<c:out value='${param.guests}'/>">
		<input type="hidden" name="children" value="${children}">
		<input type="hidden" name="mcId" value="${coupon.mcId}">
		<!-- 화면에서 본 결제 금액 : 결제하는 사이 남은 방이 바뀌어 금액이 달라지면 reserve.jsp 에서 막는다 -->
		<input type="hidden" name="expectTotal" value="${payTotal}">

		<div class="pay-layout">
			<!-- 왼쪽 : 예약 내용, 객실 옵션, 예약자, 결제 수단, 동의 -->
			<div>
				<!-- 카드 없이 묶음(group)으로 나눈다 : ① 예약 내용 ② 객실 옵션 ③ 투숙 정보(예약자·투숙객·요청사항) ④ 결제 방법 + 동의 -->
				<section class="group">
					<div class="group-head"><h3>예약 내용</h3></div>
					<div class="pay-room">
						<img id="roomPhoto" src="<%= ctx %>/room/photo.jsp?roomId=${room.roomId}" alt="<c:out value='${type.roomType}'/>">
						<div>
							<span class="eyebrow">ROOM TYPE</span>
							<div class="name"><c:out value="${type.roomType}"/> <span class="size">${room.roomSize}평</span></div>
							<div class="muted">${room.bedLabel} · 기준 ${room.baseGuests}명 / 최대 ${room.capacity}명</div>
							<div class="muted"><a href="${detailUrl}">객실 정보 보기</a></div>
						</div>
					</div>
					<div class="stay">
						<div>체크인<b><c:out value="${param.checkIn}"/></b>15:00 부터</div>
						<div>체크아웃<b><c:out value="${param.checkOut}"/></b>11:00 까지</div>
						<div>숙박<b>${nights}박</b>&nbsp;</div>
						<div>인원<b><c:out value="${param.guests}"/>명</b><c:if test="${children > 0}">성인 ${adults}명 · 어린이 ${children}명<br></c:if>기준 ${room.baseGuests}명 / 최대 ${room.capacity}명</div>
					</div>
				</section>

				<!-- 객실 옵션 : 전망(전망마다 1박 추가 요금), 조식(포함이면 투숙 인원 전원 1인 1박 추가 요금)
				     이 유형에 없거나 남은 방이 없는 전망은 고를 수 없다 -->
				<section class="group">
					<div class="group-head">
						<h3>객실 옵션</h3>
						<span class="desc">옵션에 따라 요금이 달라집니다. 남은 방이 없는 옵션은 선택할 수 없습니다.</span>
					</div>
					<h4 class="sub-title">전망</h4>
					<%-- view-pick : 전망이 1~2개여도 3칸 기준 크기로 고정 --%>
					<div class="pay-methods option-pick view-pick">
						<c:forEach var="opt" items="${viewOptions}">
							<label class="${opt.free == 0 ? 'off' : ''}">
								<%-- 옵션 이름 뒤 설명(요금 · 남은 객실)은 괄호 안 작은 회색 글씨 --%>
								<input type="radio" name="viewType" value="${opt.name}" ${opt.checked ? 'checked' : ''} ${opt.free == 0 ? 'disabled' : ''} onclick="drawOptions()"> ${opt.name}
								<span class="opt-desc">(<c:if test="${opt.price == 0}">기본 요금</c:if><c:if test="${opt.price > 0}">1박 +<fmt:formatNumber value="${opt.price}" pattern="#,###"/>원</c:if> · <c:if test="${not opt.has}">이 객실 유형에 없음</c:if><c:if test="${opt.has and opt.free == 0}">남은 객실 없음</c:if><c:if test="${opt.has and opt.free > 0}">남은 객실 ${opt.free}실</c:if>)</span>
							</label>
						</c:forEach>
					</div>
					<h4 class="sub-title">조식 <span class="opt-desc">(2층 레스토랑 07:00~10:00)</span></h4>
					<div class="pay-methods option-pick">
						<label>
							<input type="radio" name="breakfast" value="0" ${breakfastOn ? '' : 'checked'} onclick="drawOptions()"> 조식 미포함
							<span class="opt-desc">(추가 요금 없음)</span>
						</label>
						<label>
							<input type="radio" name="breakfast" value="1" ${breakfastOn ? 'checked' : ''} onclick="drawOptions()"> 조식 포함
							<span class="opt-desc">(1인 1박 +<fmt:formatNumber value="${breakfastPrice}" pattern="#,###"/>원<c:if test="${children > 0}"> · 어린이 +<fmt:formatNumber value="${childBreakfastPrice}" pattern="#,###"/>원</c:if> · 투숙 인원 <c:out value="${param.guests}"/>명 모두)</span>
						</label>
					</div>
				</section>

				<section class="group">
					<div class="group-head"><h3>투숙 정보</h3></div>

					<h4 class="sub-title">예약자</h4>
					<p class="who-line"><b><c:out value="${member.name}"/></b> · <c:out value="${member.phone}"/> · <c:out value="${member.email}"/></p>
					<p class="muted" style="margin-top:0;">정보가 다르면 <a href="<%= ctx %>/member/memberUpdateForm.jsp"><b>회원 정보 수정</b></a>에서 바꿀 수 있습니다.</p>

					<!-- 투숙객 정보 : 본인 또는 마이페이지에 등록해 둔 투숙객을 고르면 이름·연락처가 채워진다 -->
					<h4 class="sub-title">투숙객</h4>
					<div class="chips" id="guestPick">
						<button type="button" class="on" data-name="<c:out value='${member.name}'/>" data-phone="<c:out value='${member.phone}'/>" onclick="pickGuest(this)">본인</button>
						<c:forEach var="g" items="${guestList}">
							<button type="button" data-name="<c:out value='${g.name}'/>" data-phone="<c:out value='${g.phone}'/>" onclick="pickGuest(this)"><c:out value="${g.name}"/> (${g.relation})</button>
						</c:forEach>
						<button type="button" data-name="" data-phone="" onclick="pickGuest(this)">직접 입력</button>
					</div>
					<div class="short-fields">
						<p class="f-name"><label>투숙객 이름</label><input type="text" name="guestName" maxlength="50" value="<c:out value='${member.name}'/>"></p>
						<p class="f-phone"><label>투숙객 연락처</label><input type="text" name="guestPhone" maxlength="20" value="<c:out value='${member.phone}'/>"></p>
					</div>
					<p id="saveGuestRow" style="display:none;"><label><input type="checkbox" name="saveGuest" value="1"> 이 투숙객을 마이페이지에 저장해서 다음에도 불러오기</label></p>
					<p class="muted">투숙객 목록은 <a href="<%= ctx %>/mypage/guest.jsp"><b>마이페이지 &gt; 투숙객</b></a>에서 관리합니다.</p>

					<!-- 고객 요청사항 : 자주 쓰는 요청 버튼을 누르면 글이 덧붙고, 한 번 더 누르면 지워진다. 직접 써도 됨 -->
					<h4 class="sub-title">요청사항 <span class="muted">(선택)</span></h4>
					<div class="chips" id="requestPick">
						<button type="button" onclick="toggleRequest(this)">높은 층 희망</button>
						<button type="button" onclick="toggleRequest(this)">조용한 객실 희망</button>
						<button type="button" onclick="toggleRequest(this)">늦은 체크인 (21시 이후)</button>
						<button type="button" onclick="toggleRequest(this)">얼리 체크인 희망</button>
						<button type="button" onclick="toggleRequest(this)">아기 침대 요청</button>
						<button type="button" onclick="toggleRequest(this)">기념일 (케이크 문의)</button>
					</div>
					<textarea name="requestNote" maxlength="500" oninput="drawRequest()" placeholder="호텔에 전달할 내용을 적어 주세요. 요청사항은 객실 사정에 따라 제공되지 않을 수 있습니다."></textarea>
				</section>

				<section class="group">
					<div class="group-head"><h3>결제 방법</h3></div>
					<%-- 카드 정보(카드사, 번호, 할부)는 이 화면에서 받지 않는다 : [결제하기] 를 누르면 토스페이먼츠 결제창에서 입력 (pg/checkout.jsp) --%>
					<div class="pay-methods">
						<label><input type="radio" name="payMethod" value="일반결제" checked onclick="showPay()"> 일반결제</label>
						<label><input type="radio" name="payMethod" value="간편결제" onclick="showPay()"> 간편결제</label>
						<label><input type="radio" name="payMethod" value="계좌이체" onclick="showPay()"> 계좌이체</label>
					</div>
					<div class="pay-detail" id="pay-일반결제">
						<p>[결제하기] 를 누르면 카드 결제창이 열립니다. 카드사 선택, 카드 정보 입력, 할부는 결제창에서 진행합니다.</p>
						<p class="muted">※ 토스페이먼츠 테스트 결제입니다. 실제로 돈이 빠져나가지 않습니다.</p>
					</div>
					<div class="pay-detail" id="pay-간편결제" style="display:none;">
						<!-- 마이페이지에 등록한 카드 : 한 장씩 넘겨 보는 카드 칸 (가운데 카드가 결제할 카드, 앞뒤 카드는 절반만 보임)
						     ‹ › 버튼, 옆 카드 누르기, 밀어서 넘기기, 키보드 ← → 로 넘긴다. 기본 카드가 맨 앞, 처음부터 선택됨
						     맨 끝 [카드 등록] 은 마이페이지 결제수단으로 (등록하면 이 화면으로 돌아옴, 5장이 다 찼으면 안 보임).
						     결제창을 거치지 않고 고른 카드로 바로 결제 완료 (reserve.jsp) -->
						<div class="card-carousel">
							<div class="cc-view" id="cardView">
								<div class="cc-track" id="cardTrack">
									<c:forEach var="pc" items="${cardList}" varStatus="st">
										<label class="pay-card">
											<input type="radio" name="cardId" value="${pc.cardId}" ${st.first ? 'checked' : ''}>
											<span class="pc-company"><c:out value="${pc.cardCompany}"/></span>
											<span class="pc-no">**** <c:out value="${pc.last4}"/></span>
											<span class="pc-name"><c:if test="${pc.cardName != pc.cardCompany}"><c:out value="${pc.cardName}"/></c:if><c:if test="${pc.defaultCard}"> 기본</c:if></span>
										</label>
									</c:forEach>
									<c:if test="${!cardFull}">
										<a class="pay-card pay-card-add" href="#">
											<span class="pc-plus">+</span>
											<span>카드 등록</span>
										</a>
									</c:if>
								</div>
							</div>
							<div class="cc-nav">
								<button type="button" class="cc-prev" id="cardPrev" title="이전 카드">‹</button>
								<span class="cc-dots" id="cardDots"></span>
								<button type="button" class="cc-next" id="cardNext" title="다음 카드">›</button>
							</div>
						</div>
						<c:if test="${empty cardList}">
							<p class="muted">등록한 카드가 없습니다. [카드 등록] 을 눌러 카드를 등록하면 간편결제를 쓸 수 있습니다.</p>
						</c:if>
						<p class="muted">※ [결제하기] 를 누르면 고른 카드로 바로 결제됩니다. (일시불)</p>
					</div>
					<div class="pay-detail" id="pay-계좌이체" style="display:none;">
						<p>입금 계좌 : <b>잠잠은행 000-0000-0000</b> (예금주 호텔잠잠)</p>
						<p><label>입금자명</label><input type="text" name="depositor" value="<c:out value='${member.name}'/>"></p>
						<p class="muted">※ 체크인 전날까지 입금해 주세요.</p>
					</div>

					<h4 class="sub-title">취소 규정</h4>
					<p class="muted" style="margin-top:0;">
						체크인 날짜 전까지는 마이페이지에서 무료로 취소할 수 있습니다.<br>
						체크인 당일부터는 온라인 취소가 불가능하며 호텔로 문의해 주세요.
					</p>
					<div class="agree">
						<label><input type="checkbox" name="agree" value="1"> 예약 내용과 취소 규정을 확인했으며, 결제에 동의합니다. (필수)</label>
					</div>
				</section>
			</div>

			<!-- 오른쪽 : 금액 내역 (스크롤해도 따라옴). 옵션을 바꾸면 drawOptions() 가 다시 계산해서 채운다 -->
			<div>
				<div class="box box-key pay-sum">
					<span class="eyebrow">PAYMENT</span>
					<table class="sum">
						<tr><td>객실 1박 요금</td><td id="saleCell"><fmt:formatNumber value="${room.salePrice}" pattern="#,###"/>원</td></tr>
						<tr id="originRow" style="${room.discountRate > 0 ? '' : 'display:none;'}"><td class="muted" colspan="2" id="originCell">정가 <fmt:formatNumber value="${room.price}" pattern="#,###"/>원에서 ${room.discountRate}% 할인</td></tr>
						<tr id="viewRow" style="${room.viewPrice > 0 ? '' : 'display:none;'}"><td id="viewLabel">전망 (${room.viewType})</td><td id="viewCell">+<fmt:formatNumber value="${room.viewPrice}" pattern="#,###"/>원</td></tr>
						<c:if test="${extraGuests > 0}">
							<tr><td>인원 추가 (${extraGuests}명)</td><td id="extraCell">+<fmt:formatNumber value="${extraGuests * room.extraPrice}" pattern="#,###"/>원</td></tr>
						</c:if>
						<tr><td>객실 요금 (${nights}박)</td><td id="roomTotalCell"><fmt:formatNumber value="${roomTotal}" pattern="#,###"/>원</td></tr>
						<c:if test="${coupon != null}">
							<tr class="minus"><td>쿠폰 할인 (${coupon.discountRate}%)<br><span class="muted"><c:out value="${coupon.couponName}"/></span></td><td id="couponCell">−<fmt:formatNumber value="${couponDiscount}" pattern="#,###"/>원</td></tr>
						</c:if>
						<tr id="breakfastSum" style="${breakfastTotal > 0 ? '' : 'display:none;'}"><td id="breakfastLabel">조식 (<c:if test="${children > 0}">성인 ${adults}명 · 어린이 ${children}명</c:if><c:if test="${children == 0}"><c:out value="${param.guests}"/>명</c:if> × ${nights}박)</td><td id="breakfastAmount">+<fmt:formatNumber value="${breakfastTotal}" pattern="#,###"/>원</td></tr>
						<tr class="total"><td>총 결제 금액</td><td id="payTotalCell"><fmt:formatNumber value="${payTotal}" pattern="#,###"/>원</td></tr>
					</table>

					<!-- 쿠폰 고르기 : 내 쿠폰함에서 지금 쓸 수 있는 쿠폰만 나온다. 고르면 같은 화면을 다시 열어 금액 계산 -->
					<label class="muted">쿠폰 (내 쿠폰함 ${usableCoupons.size()}장)</label>
					<select id="couponSelect" class="coupon-select" onchange="applyCoupon(this.value)">
						<option value="">쿠폰 사용 안 함</option>
						<c:forEach var="mc" items="${usableCoupons}">
							<option value="${mc.mcId}" ${mc.mcId == coupon.mcId ? 'selected' : ''}><c:out value="${mc.couponName}"/> (${mc.discountRate}%, ~${mc.endDate})</option>
						</c:forEach>
					</select>
					<p class="muted" style="margin-top:6px;"><a href="<%= ctx %>/mypage/coupon.jsp">쿠폰함에서 쿠폰 받기 →</a></p>

					<input type="submit" id="payBtn" class="btn btn-gold btn-block" value="<fmt:formatNumber value='${payTotal}' pattern='#,###'/>원 결제하기">
				</div>
			</div>
		</div>
	</form>
</div>

<script>
	// 고른 결제 방법의 입력 칸만 보이기
	function showPay() {
		var radios = document.pf.payMethod;
		for (var i = 0; i < radios.length; i++) {
			document.getElementById("pay-" + radios[i].value).style.display = radios[i].checked ? "" : "none";
		}
	}

	// 지금 고른 객실·옵션으로 이 화면을 다시 열 주소의 ? 뒤 부분 (쿠폰 mcId 는 따로 붙임)
	function payFormQuery() {
		var f = document.pf;
		return "roomType=" + encodeURIComponent(f.roomType.value)
				+ "&checkIn=" + f.checkIn.value + "&checkOut=" + f.checkOut.value + "&guests=" + f.guests.value + "&children=" + f.children.value
				+ "&viewType=" + encodeURIComponent(f.viewType.value) + "&breakfast=" + f.breakfast.value;
	}

	// 고른 쿠폰 번호(mcId)를 붙여서 이 화면을 다시 연다 (금액은 서버에서 다시 계산, 고른 옵션도 유지)
	function applyCoupon(mcId) {
		location.href = "payForm.jsp?" + payFormQuery() + "&mcId=" + mcId;
	}

	// 간편결제 [카드 등록] : 마이페이지 결제수단으로 가서, 등록하면 지금 고른 옵션·쿠폰 그대로 이 화면으로 돌아온다
	function goCardRegister() {
		var back = payFormQuery() + (document.pf.mcId.value != "" ? "&mcId=" + document.pf.mcId.value : "");
		location.href = "<%= ctx %>/mypage/card.jsp?back=" + encodeURIComponent(back);
		return false;
	}

	// ===== 간편결제 카드 넘기기 (네이버페이처럼 한 장씩) =====
	//   가운데 카드 = 결제할 카드 (그 카드의 라디오를 체크). [카드 등록] 이 가운데면 아무 카드도 체크하지 않는다
	//   카드 폭 200px + 간격 14px : 줄(track)의 왼쪽 위치를 "보이는 칸 가운데 - (카드 반 폭 + 앞 카드들 폭)" 으로 옮긴다 (CSS 와 같은 값)
	var CARD_W = 200, CARD_GAP = 14;
	var cardIndex = 0;     // 지금 가운데 있는 카드 번호
	var cardSwiped = false; // 방금 밀어서 넘겼으면 그 클릭은 무시

	function cardSlides() {
		return document.querySelectorAll("#cardTrack .pay-card");
	}
	function showCardSlide(i) {
		var list = cardSlides();
		if (i < 0) i = 0;
		if (i > list.length - 1) i = list.length - 1;
		cardIndex = i;
		document.getElementById("cardTrack").style.left = "calc(50% - " + (CARD_W / 2 + i * (CARD_W + CARD_GAP)) + "px)";
		var dots = "";
		for (var k = 0; k < list.length; k++) {
			list[k].classList.toggle("on", k == i);
			list[k].classList.toggle("side", k == i - 1 || k == i + 1);
			var radio = list[k].querySelector("input");
			if (radio) radio.checked = (k == i);
			dots += '<button type="button" class="' + (k == i ? "on" : "") + '" data-i="' + k + '" aria-label="' + (k + 1) + '"></button>';
		}
		document.getElementById("cardDots").innerHTML = dots;
		document.getElementById("cardPrev").disabled = (i == 0);
		document.getElementById("cardNext").disabled = (i == list.length - 1);
	}
	function slideIndexOf(el) {
		var list = cardSlides();
		for (var k = 0; k < list.length; k++) {
			if (list[k] == el) return k;
		}
		return -1;
	}

	(function () {
		var view = document.getElementById("cardView");
		var track = document.getElementById("cardTrack");
		document.getElementById("cardPrev").onclick = function () { showCardSlide(cardIndex - 1); };
		document.getElementById("cardNext").onclick = function () { showCardSlide(cardIndex + 1); };
		document.getElementById("cardDots").onclick = function (e) {
			var b = e.target.closest("button");
			if (b) showCardSlide(Number(b.dataset.i));
		};

		// 카드 누르기 : 옆 카드면 가운데로 넘기고, 가운데 [카드 등록] 이면 등록 화면으로
		track.addEventListener("click", function (e) {
			var slide = e.target.closest(".pay-card");
			if (!slide) return;
			if (cardSwiped) {
				e.preventDefault();
				cardSwiped = false;
				return;
			}
			var i = slideIndexOf(slide);
			if (i != cardIndex) {
				e.preventDefault();
				showCardSlide(i);
			} else if (slide.classList.contains("pay-card-add")) {
				e.preventDefault();
				goCardRegister();
			}
		});
		// 키보드로 라디오를 바꾼 경우 (← →) 그 카드를 가운데로
		track.addEventListener("change", function (e) {
			showCardSlide(slideIndexOf(e.target.closest(".pay-card")));
		});

		// 밀어서 넘기기 (마우스 끌기, 손가락) : 40px 넘게 밀면 한 장
		var startX = null;
		view.addEventListener("pointerdown", function (e) { startX = e.clientX; });
		view.addEventListener("pointerup", function (e) {
			if (startX == null) return;
			var dx = e.clientX - startX;
			startX = null;
			if (Math.abs(dx) > 40) {
				cardSwiped = true;
				showCardSlide(cardIndex + (dx < 0 ? 1 : -1));
				setTimeout(function () { cardSwiped = false; }, 0);   // 이어지는 click 한 번만 무시
			}
		});
		view.addEventListener("pointercancel", function () { startX = null; });
		view.addEventListener("dragstart", function (e) { e.preventDefault(); });
	})();

	// 투숙객 고르기 : 버튼에 담아 둔 이름·연락처를 입력칸에 채운다. [직접 입력]이면 비우고 저장 체크 칸을 보여줌
	function pickGuest(btn) {
		var f = document.pf;
		var buttons = document.querySelectorAll("#guestPick button");
		for (var i = 0; i < buttons.length; i++) buttons[i].className = "";
		btn.className = "on";
		f.guestName.value = btn.dataset.name;
		f.guestPhone.value = btn.dataset.phone;
		document.getElementById("saveGuestRow").style.display = (btn.dataset.name == "") ? "" : "none";
		if (btn.dataset.name == "") f.guestName.focus();
	}

	// ===== 요청사항 버튼 =====
	// 요청사항 글을 쉼표로 나눈 조각들 (앞뒤 공백, 빈 조각은 뺌)
	function requestParts() {
		var parts = document.pf.requestNote.value.split(",");
		var list = [];
		for (var i = 0; i < parts.length; i++) {
			if (parts[i].trim() != "") list.push(parts[i].trim());
		}
		return list;
	}

	// 버튼을 누르면 그 문구를 덧붙이고, 이미 들어 있으면(버튼이 켜져 있으면) 그 문구를 지운다
	function toggleRequest(btn) {
		var text = btn.textContent;
		var parts = requestParts();
		var idx = parts.indexOf(text);
		if (idx >= 0) {
			parts.splice(idx, 1);
		} else {
			parts.push(text);
		}
		document.pf.requestNote.value = parts.join(", ");
		drawRequest();
	}

	// 글에 들어 있는 문구의 버튼만 켜진 상태로 (직접 지우거나 고쳐도 버튼 상태가 맞게)
	function drawRequest() {
		var parts = requestParts();
		var buttons = document.querySelectorAll("#requestPick button");
		for (var i = 0; i < buttons.length; i++) {
			buttons[i].className = parts.indexOf(buttons[i].textContent) >= 0 ? "on" : "";
		}
	}

	// ===== 객실 옵션 (전망, 조식) : 고른 옵션에 맞게 오른쪽 금액 표를 다시 계산 =====
	//   계산 방법은 inc/reserveCheck.jsp 와 같다. 결제할 때 서버가 다시 계산해서 expectTotal 과 비교한다
	var VIEWS = {   // 고를 수 있는 전망 → 그 전망으로 배정될 객실의 요금 (정가, 할인율, 할인가, 전망 요금, 인원 추가 요금)
		<%= viewJs %>
	};
	var BREAKFAST_PRICE = ${breakfastPrice};   // 1인 1박 (Room.BREAKFAST_PRICE)
	var NIGHTS = ${nights};
	var GUESTS = <%= guests %>;
	var CHILDREN = <%= children %>;                        // 그중 어린이 (조식 반값)
	var ADULTS = GUESTS - CHILDREN;
	var CHILD_BREAKFAST_PRICE = ${childBreakfastPrice};   // 어린이 1인 1박 (Room.CHILD_BREAKFAST_PRICE)
	var COUPON_RATE = ${coupon == null ? 0 : coupon.discountRate};
	var EN = ${sessionScope.LANG == 'en'};   // 영어 화면이면 금액 글자를 영어로 (번역 스크립트는 처음 한 번만 바꾸므로)
	var VIEW_EN = { "시티뷰": "City view", "파크뷰": "Park view", "오션뷰": "Ocean view" };

	// 150000 → "150,000"
	function comma(n) {
		return String(n).replace(/\B(?=(\d{3})+(?!\d))/g, ",");
	}
	// 150000 → "150,000원" (영어 : "KRW 150,000")
	function won(n) {
		return EN ? "KRW " + comma(n) : comma(n) + "원";
	}
	function setText(id, text) {
		var el = document.getElementById(id);
		if (el) el.textContent = text;
	}
	function show(id, on) {
		var el = document.getElementById(id);
		if (el) el.style.display = on ? "" : "none";
	}

	function drawOptions() {
		var f = document.pf;
		var viewName = f.viewType.value;
		var v = VIEWS[viewName];
		if (!v) return;
		var night = v.sale + v.view + v.extra;                 // 1박 요금 (Room.getNightPrice)
		var roomTotal = night * NIGHTS;
		var afterCoupon = Math.floor(roomTotal * (100 - COUPON_RATE) / 100);
		// 조식 : (성인 x 성인 요금 + 어린이 x 반값) x 박 수 (Room.breakfastPerNight)
		var breakfast = f.breakfast.value == "1" ? (ADULTS * BREAKFAST_PRICE + CHILDREN * CHILD_BREAKFAST_PRICE) * NIGHTS : 0;
		var total = afterCoupon + breakfast;

		document.getElementById("roomPhoto").src = "<%= ctx %>/room/photo.jsp?roomId=" + v.roomId;
		setText("saleCell", won(v.sale));
		show("originRow", v.rate > 0);
		setText("originCell", EN ? "List price " + won(v.price) + ", " + v.rate + "% off" : "정가 " + won(v.price) + "에서 " + v.rate + "% 할인");
		show("viewRow", v.view > 0);
		setText("viewLabel", EN ? "View (" + VIEW_EN[viewName] + ")" : "전망 (" + viewName + ")");
		setText("viewCell", "+" + won(v.view));
		setText("extraCell", "+" + won(v.extra));
		setText("roomTotalCell", won(roomTotal));
		setText("couponCell", "−" + won(roomTotal - afterCoupon));
		show("breakfastSum", breakfast > 0);
		if (CHILDREN > 0) {
			setText("breakfastLabel", EN ? "Breakfast (" + ADULTS + " adult(s) · " + CHILDREN + " child(ren) × " + NIGHTS + " night(s))"
					: "조식 (성인 " + ADULTS + "명 · 어린이 " + CHILDREN + "명 × " + NIGHTS + "박)");
		} else {
			setText("breakfastLabel", EN ? "Breakfast (" + GUESTS + " × " + NIGHTS + " night(s))" : "조식 (" + GUESTS + "명 × " + NIGHTS + "박)");
		}
		setText("breakfastAmount", "+" + won(breakfast));
		setText("payTotalCell", won(total));
		document.getElementById("payBtn").value = EN ? "Pay " + won(total) : won(total) + " 결제하기";
		f.expectTotal.value = total;
	}

	// 결제 버튼 잠그기 / 풀기 (더블클릭으로 두 번 제출되는 것을 막음)
	function lockPay(lock) {
		document.getElementById("payBtn").disabled = lock;
	}

	// [결제하기] : 입력 검사 → 확인창 → 버튼 잠그고 제출
	function checkPay(f) {
		if (!f.agree.checked) {
			alert("취소 규정을 확인하고 결제에 동의해 주세요.");
			return false;
		}
		if (f.guestName.value.trim() == "" || f.guestPhone.value.trim() == "") {
			alert("투숙객 이름과 연락처를 입력해 주세요.");
			return false;
		}
		if (f.payMethod.value == "계좌이체" && f.depositor.value.trim() == "") {
			alert("입금자명을 입력해 주세요.");
			return false;
		}
		// 간편결제는 등록 카드를 하나 골라야 한다 (카드가 한 장이면 f.cardId 가 목록이 아니라 칸 하나)
		if (f.payMethod.value == "간편결제" && !document.querySelector("input[name=cardId]:checked")) {
			alert("간편결제에 사용할 카드를 선택하거나 [카드 등록] 으로 카드를 등록해 주세요.");
			return false;
		}
		var ask = f.payMethod.value == "계좌이체" ? "예약하시겠습니까?"
				: f.payMethod.value == "간편결제" ? "선택한 카드로 결제하시겠습니까?" : "결제창을 열어 결제하시겠습니까?";
		if (!confirm(ask)) return false;
		lockPay(true);
		return true;
	}

	// 뒤로 가기로 돌아오면 (오류 안내 후 history.go(-1) 포함) 버튼을 풀고, 남아 있는 선택에 맞게 칸을 다시 보여줌
	window.addEventListener("pageshow", function () {
		lockPay(false);
		showPay();
		// 간편결제 카드 : 체크돼 있던 카드를 가운데로 (없으면 첫 카드, 카드가 없으면 [카드 등록])
		var checkedCard = document.querySelector("#cardTrack input:checked");
		showCardSlide(checkedCard ? slideIndexOf(checkedCard.closest(".pay-card")) : 0);
		drawOptions();
		drawRequest();
	});
</script>
<%@ include file="/inc/footer.jsp" %>
