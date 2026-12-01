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
	※ 실제 결제사(PG) 연동이 없는 모의 결제 : 카드번호는 화면에서만 확인하고 끝 4자리만 서버로 보낸다.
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
					<div class="pay-methods">
						<label><input type="radio" name="payMethod" value="카드결제" checked onclick="showPay()"> 카드결제</label>
						<label><input type="radio" name="payMethod" value="계좌이체" onclick="showPay()"> 계좌이체</label>
					</div>
					<div class="pay-detail" id="pay-카드결제">
						<!-- 등록 카드 : 고르면 카드사·카드 번호 칸은 숨긴다. [다른 카드]면 cardId 가 비고 카드사와 번호를 직접 넣는다. 별칭은 () 안에 (따로 안 정했으면 생략) -->
						<c:if test="${not empty cardList}">
							<p>
								<label>등록 카드</label>
								<select name="cardId" onchange="showCard()">
									<c:forEach var="pc" items="${cardList}">
										<option value="${pc.cardId}"><c:out value="${pc.label}"/><c:if test="${pc.cardName != pc.cardCompany}"> (<c:out value="${pc.cardName}"/>)</c:if></option>
									</c:forEach>
									<option value="">다른 카드</option>
								</select>
							</p>
						</c:if>
						<p id="cardCompanyRow">
							<label>카드사</label>
							<select name="cardCompany">
								<option>신한카드</option><option>국민카드</option><option>삼성카드</option>
								<option>현대카드</option><option>롯데카드</option><option>하나카드</option><option>우리카드</option><option>BC카드</option>
							</select>
						</p>
						<!-- 카드 번호 칸은 name 이 없어서 서버로 가지 않는다. 끝 4자리만 newLast4 에 담아 보낸다 -->
						<p id="cardNoRow">
							<label>카드 번호</label>
							<input type="text" id="cardNo" maxlength="19" placeholder="0000-0000-0000-0000" inputmode="numeric" autocomplete="off" oninput="formatCardNo(this)">
							<input type="hidden" name="newLast4">
						</p>
						<p>
							<label>할부</label>
							<select name="installment">
								<option>일시불</option><option>2개월</option><option>3개월</option><option>6개월</option>
							</select>
						</p>
						<p class="muted"><a href="<%= ctx %>/mypage/card.jsp"><b>마이페이지 &gt; 결제수단</b></a></p>
						<p class="muted">※ 수업용 모의 결제입니다. 실제 카드 결제는 이루어지지 않습니다.</p>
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

	// 등록 카드를 골랐으면 카드사·카드 번호 칸을 숨긴다 (등록 카드가 없으면 cardId 칸 자체가 없음)
	function showCard() {
		var sel = document.pf.cardId;
		var show = (sel && sel.value != "") ? "none" : "";
		document.getElementById("cardCompanyRow").style.display = show;
		document.getElementById("cardNoRow").style.display = show;
	}

	// 카드 번호 : 숫자만 남기고 4자리마다 - 를 넣는다
	function formatCardNo(box) {
		box.value = box.value.replace(/[^0-9]/g, "").substring(0, 16).replace(/(\d{4})(?=\d)/g, "$1-");
	}

	// 고른 쿠폰 번호(mcId)를 붙여서 이 화면을 다시 연다 (금액은 서버에서 다시 계산, 고른 옵션도 유지)
	function applyCoupon(mcId) {
		var f = document.pf;
		location.href = "payForm.jsp?roomType=" + encodeURIComponent(f.roomType.value)
				+ "&checkIn=" + f.checkIn.value + "&checkOut=" + f.checkOut.value + "&guests=" + f.guests.value + "&children=" + f.children.value
				+ "&viewType=" + encodeURIComponent(f.viewType.value) + "&breakfast=" + f.breakfast.value
				+ "&mcId=" + mcId;
	}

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
		// 다른 카드(직접 입력)로 결제할 때만 카드 번호를 확인하고 끝 4자리만 보낸다
		f.newLast4.value = "";
		if (f.payMethod.value == "카드결제" && !(f.cardId && f.cardId.value != "")) {
			var no = document.getElementById("cardNo").value.replace(/-/g, "");
			if (!/^[0-9]{15,16}$/.test(no)) {
				alert("카드 번호 15~16자리를 입력해 주세요.");
				return false;
			}
			f.newLast4.value = no.substring(no.length - 4);
		}
		if (!confirm("결제하시겠습니까?")) return false;
		lockPay(true);
		return true;
	}

	// 뒤로 가기로 돌아오면 (오류 안내 후 history.go(-1) 포함) 버튼을 풀고, 남아 있는 선택에 맞게 칸을 다시 보여줌
	window.addEventListener("pageshow", function () {
		lockPay(false);
		showPay();
		showCard();
		drawOptions();
		drawRequest();
	});
</script>
<%@ include file="/inc/footer.jsp" %>
