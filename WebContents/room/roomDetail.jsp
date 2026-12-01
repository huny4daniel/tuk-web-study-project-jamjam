<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*,java.util.*,my.util.*,my.dao.*,my.model.*" %>
<%@ include file="/inc/header.jsp" %>
<%--
	객실 유형 상세 (메인 인기 객실·추천 객실, 결제 화면의 [객실 정보 보기], 마이페이지 예약 내역에서 들어옴)
	주소 : roomDetail.jsp?roomType=디럭스  (예전 주소 roomDetail.jsp?roomId=3 도 그 객실의 유형으로 보여줌)
	호실이 아니라 유형 단위 : 리뷰는 같은 유형의 모든 호실 리뷰, 달력은 그 날 밤 이 유형의 방이 전부 찼을 때만 '마감'
--%>
<%
	String roomType = request.getParameter("roomType");

	Connection conn = ConnectionProvider.getConnection();
	RoomType type = null;
	List<Room> roomsOfType = null;          // 이 유형의 호실들 (달력 계산용)
	List<Review> reviewList = null;
	List<Reservation> bookedList = null;    // 이 유형 객실들의 앞으로의 예약
	try {
		RoomDao roomDao = new RoomDao();
		String roomIdStr = request.getParameter("roomId");
		if ((roomType == null || roomType.equals("")) && roomIdStr != null) {
			try {
				Room one = roomDao.selectById(conn, Integer.parseInt(roomIdStr));
				roomType = one == null ? null : one.getRoomType();
			} catch (NumberFormatException e) {
				// 숫자가 아닌 roomId 는 무시 (아래에서 '없는 객실' 안내)
			}
		}
		if (roomType != null) {
			type = roomDao.selectType(conn, roomType, null, null, 1);
			roomsOfType = roomDao.selectByType(conn, roomType);
			reviewList = new ReviewDao().selectByRoomType(conn, roomType);
			bookedList = new ReservationDao().selectBookedByType(conn, roomType);
		}
	} finally {
		JdbcUtil.close(conn);
	}

	if (type == null) {
		out.println("<script>alert('없는 객실입니다.'); location.href='roomList.jsp';</script>");
		return;
	}
	Room room = type.getRoom();   // 대표 객실 (크기·인원·요금·설명)
	// 편의시설 "WiFi,TV,욕조" -> 배열로 나눠서 태그처럼 보여주기
	String[] amenityList = room.getAmenities() == null ? new String[0] : room.getAmenities().split(",");
	// 이 유형의 전망별 1박 요금 (할인가 + 전망 추가 요금) : 쉼표는 화면에서 fmt:formatNumber 로 붙인다
	List<String[]> viewPrices = new ArrayList<String[]>();
	for (String v : type.getViews()) {
		viewPrices.add(new String[] { v, String.valueOf(room.getSalePrice() + room.viewPriceOf(v)) });
	}
%>
<c:set var="type" value="<%= type %>"/>
<c:set var="room" value="<%= room %>"/>
<c:set var="roomsOfType" value="<%= roomsOfType %>"/>
<c:set var="reviewList" value="<%= reviewList %>"/>
<c:set var="amenityList" value="<%= amenityList %>"/>
<c:set var="bookedList" value="<%= bookedList %>"/>
<c:set var="viewPrices" value="<%= viewPrices %>"/>
<c:set var="breakfastPrice" value="<%= Room.BREAKFAST_PRICE %>"/>
<%
	// 인원 선택 칸의 처음 값 (목록에서 가져온 인원, 없거나 잘못되면 1명)
	int selGuests = 1;
	try {
		selGuests = Integer.parseInt(request.getParameter("guests"));
	} catch (Exception e) {
		// 기본 1명
	}
	// 그중 어린이 수 (목록·결제 화면에서 가져온 값, 없거나 잘못되면 0)
	int selChildren = 0;
	try {
		selChildren = Integer.parseInt(request.getParameter("children"));
	} catch (Exception e) {
		// 기본 0명
	}
	if (selChildren < 0 || selChildren >= selGuests) selChildren = 0;
%>
<c:set var="selGuests" value="<%= selGuests %>"/>
<c:set var="selChildren" value="<%= selChildren %>"/>

<div class="container">
	<p><a class="muted" href="javascript:history.back()">← 이전 화면으로</a></p>
	<div class="detail">

		<!-- 왼쪽 : 객실 정보 + 리뷰 -->
		<div class="left">
			<img class="main-photo" src="<%= ctx %>/room/photo.jsp?roomId=${room.roomId}" alt="<c:out value='${type.roomType}'/>">
			<div class="room-head">
				<span class="eyebrow">ROOM TYPE · ${type.totalCount}실 운영</span>
				<h1><c:out value="${type.roomType}"/> <span class="size">${room.roomSize}평 · ${room.roomSizeM2}㎡</span></h1>
				<c:if test="${type.reviewCount == 0}"><span class="new">NEW</span> <span class="muted">아직 리뷰가 없는 객실입니다</span></c:if>
				<c:if test="${type.reviewCount > 0}"><span class="stars">★</span> <b><fmt:formatNumber value="${type.avgRating}" pattern="0.0"/></b> <span class="muted">· 리뷰 ${type.reviewCount}개 · 누적 예약 ${type.resCount}건</span></c:if>
			</div>
			<div class="spec">
				<div>GUESTS<b>기준 ${room.baseGuests}인 / 최대 ${room.capacity}인</b></div>
				<div>VIEW<b>${type.viewText}</b></div>
				<div>BEDS<b>${room.bedLabel}</b></div>
				<div>BREAKFAST<b>선택 (1인 +<fmt:formatNumber value="${breakfastPrice}" pattern="#,###"/>원)</b></div>
				<div>NON-SMOKING<b>전 객실 금연</b></div>
			</div>
			<p class="pre"><c:out value="${room.description}"/></p>
			<p style="margin-bottom:40px;">
				<c:forEach var="a" items="${amenityList}"><span class="badge">${a}</span></c:forEach>
			</p>

			<!-- 예약 현황 달력 : 이 유형의 방이 그 날 밤 모두 찼으면 '마감', 날짜를 누르면 오른쪽 예약 폼에 체크인/체크아웃이 들어간다 -->
			<section class="group">
				<div class="group-head">
					<h3>예약 현황</h3>
					<span class="desc">체크인 날짜를 누른 뒤 체크아웃 날짜를 누르세요. 줄이 그어진 날은 이 객실 유형의 방이 모두 찬 날입니다.</span>
				</div>
				<div class="cal-nav">
					<button type="button" class="btn btn-small btn-line" onclick="moveMonth(-1)">‹ 이전</button>
					<button type="button" class="btn btn-small btn-line" onclick="moveMonth(1)">다음 ›</button>
				</div>
				<div id="calendar" class="calendar"></div>
				<div class="cal-legend"><span class="c-free"></span>예약 가능 <span class="c-booked"></span>예약 마감 <span class="c-sel"></span>선택한 기간</div>
			</section>

			<section class="group">
				<div class="group-head">
					<h3>투숙객 리뷰<span class="count">${type.reviewCount}개</span></h3>
					<c:if test="${type.reviewCount > 0}"><span><span class="stars">★</span> <b><fmt:formatNumber value="${type.avgRating}" pattern="0.0"/></b></span></c:if>
				</div>
				<c:if test="${empty reviewList}">
					<p class="muted">아직 작성된 리뷰가 없습니다.</p>
				</c:if>
				<c:forEach var="review" items="${reviewList}">
					<div class="review">
						<div class="head">
							<span class="stars"><c:forEach begin="1" end="${review.rating}">★</c:forEach><c:forEach begin="${review.rating + 1}" end="5">☆</c:forEach></span>
							&nbsp;${review.userId} · <fmt:formatDate value="${review.regDate}" pattern="yyyy-MM-dd"/>
						</div>
						<div class="pre"><c:out value="${review.content}"/></div>
					</div>
				</c:forEach>
				<p class="muted">※ 리뷰는 숙박을 마친 고객만 마이페이지에서 작성할 수 있습니다.</p>
			</section>
		</div>

		<!-- 오른쪽 : 예약 폼 → 결제 화면 (전망·조식은 결제 화면에서 고름) -->
		<div class="right">
			<div class="box box-key reserve-box">
				<span class="eyebrow">RESERVATION</span>
				<div class="price" style="margin-bottom:20px;">
					<c:if test="${room.discountRate > 0}">
						<span class="rate">${room.discountRate}%</span><br>
					</c:if>
					<span class="sale"><fmt:formatNumber value="${type.minPrice}" pattern="#,###"/>원~</span> <span class="unit">/ 1박 (기준 ${room.baseGuests}인)</span>
					<div class="muted">
						전망별 1박 :
						<c:forEach var="vp" items="${viewPrices}" varStatus="st">${vp[0]} <fmt:formatNumber value="${vp[1]}" pattern="#,###"/>원<c:if test="${not st.last}"> · </c:if></c:forEach>
					</div>
					<c:if test="${room.extraPrice > 0 and room.capacity > room.baseGuests}">
						<div class="muted">기준 인원 초과 시 1인당 1박 +<fmt:formatNumber value="${room.extraPrice}" pattern="#,###"/>원</div>
					</c:if>
					<div class="muted">조식 포함 선택 시 1인 1박 +<fmt:formatNumber value="${breakfastPrice}" pattern="#,###"/>원</div>
				</div>

				<%-- 체크인·체크아웃 칸을 누르면 메인과 같은 기간 선택 달력(js/rangePicker.js)이 열린다. 칸은 readonly, 실제 값은 hidden 칸 --%>
				<form name="rf" action="../reserve/payForm.jsp" method="get" onsubmit="return checkForm(this)" data-range-picker data-short="yes" data-lang="${sessionScope.LANG == 'en' ? 'en' : 'ko'}">
					<input type="hidden" name="roomType" value="<c:out value='${type.roomType}'/>">
					<div class="dates">
						<p><label for="checkInText">체크인</label><input type="text" id="checkInText" class="rp-in" readonly inputmode="none" autocomplete="off" placeholder="날짜 선택"><input type="hidden" name="checkIn" value="<c:out value='${param.checkIn}'/>"></p>
						<p><label for="checkOutText">체크아웃</label><input type="text" id="checkOutText" class="rp-out" readonly inputmode="none" autocomplete="off" placeholder="날짜 선택"><input type="hidden" name="checkOut" value="<c:out value='${param.checkOut}'/>"></p>
						<div class="range-picker" hidden></div>   <%-- 날짜 칸 바로 아래에 뜨도록 .dates 안에 둔다 --%>
					</div>
					<%-- 인원 선택은 모든 화면에서 1 ~ 5명 (객실 최대 인원 검사는 checkForm)
					     칸을 누르면 [−] [+] 패널(js/guestPicker.js)이 열리고, 값이 바뀌면 hidden 칸의 onchange 로 예상 금액을 다시 계산 --%>
					<div class="guest-picker" data-guest-picker data-max="5"><label for="guestsText">인원 (이 객실 최대 ${room.capacity}명)</label><button type="button" id="guestsText" class="gp-toggle gp-boxed">성인 ${selGuests - selChildren}명</button><input type="hidden" name="guests" value="${selGuests}" onchange="calc()"><input type="hidden" name="children" value="${selChildren}"></div>
					<div class="estimate" id="estimate">날짜를 선택하면 예상 금액이 표시됩니다.</div>
					<% if (loginId == null) { %>
						<a class="btn btn-gold btn-block" href="<%= ctx %>/member/loginForm.jsp">로그인 후 예약하기</a>
					<% } else { %>
						<input type="submit" class="btn btn-gold btn-block" value="예약하기">
						<p class="muted" style="text-align:center; margin:10px 0 0 0;">다음 화면에서 전망·조식, 쿠폰, 결제 방법을 선택합니다</p>
					<% } %>
				</form>
			</div>
		</div>
	</div>
</div>

<script>
	// 이 유형의 호실 번호(roomId)들과, 그 호실들의 예약된 기간 (서버에서 받은 값을 자바스크립트 배열로)
	//   예) [ {roomId: 3, checkIn:"2026-12-24", checkOut:"2026-12-26"}, ... ]  → 3번 방은 24일, 25일 밤이 예약됨
	var ROOM_IDS = [ <c:forEach var="r" items="${roomsOfType}" varStatus="st">${r.roomId}<c:if test="${not st.last}">, </c:if></c:forEach> ];
	var booked = [
		<c:forEach var="b" items="${bookedList}">{ roomId: ${b.roomId}, checkIn: "${b.checkIn}", checkOut: "${b.checkOut}" },</c:forEach>
	];

	// 그 방이 checkIn ~ checkOut 사이에 예약이 있나? (서버의 중복 예약 검사와 같은 조건)
	function roomBusy(roomId, checkIn, checkOut) {
		for (var i = 0; i < booked.length; i++) {
			if (booked[i].roomId == roomId && booked[i].checkIn < checkOut && booked[i].checkOut > checkIn) return true;
		}
		return false;
	}

	// checkIn ~ checkOut 동안 계속 비어 있는 방이 하나라도 있나? (중간에 방을 옮기지 않고 묵을 수 있어야 함)
	function hasFreeRoom(checkIn, checkOut) {
		for (var i = 0; i < ROOM_IDS.length; i++) {
			if (!roomBusy(ROOM_IDS[i], checkIn, checkOut)) return true;
		}
		return false;
	}

	// 숫자 -> 'yyyy-MM-dd' 문자열 (시간대 문제를 피하려고 직접 만든다)
	function dateStr(y, m, d) {
		return y + "-" + (m < 10 ? "0" + m : m) + "-" + (d < 10 ? "0" + d : d);
	}
	// 'yyyy-MM-dd' 의 다음 날
	function nextDay(day) {
		var d = new Date(Number(day.substring(0, 4)), Number(day.substring(5, 7)) - 1, Number(day.substring(8, 10)) + 1);
		return dateStr(d.getFullYear(), d.getMonth() + 1, d.getDate());
	}

	// 그 날 밤 이 유형의 방이 모두 찼나?
	function isBooked(day) {
		return !hasFreeRoom(day, nextDay(day));
	}

	// 달력 글자 (영어 화면이면 영어)
	var isEn = ${sessionScope.LANG == 'en'};
	var WEEK = isEn ? ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"] : ["일", "월", "화", "수", "목", "금", "토"];
	var MONTHS = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"];

	var now = new Date();
	var todayStr = dateStr(now.getFullYear(), now.getMonth() + 1, now.getDate());
	var calYear = now.getFullYear();
	var calMonth = now.getMonth() + 1;   // 1 ~ 12, 달력 왼쪽에 보여줄 달

	// 체크인 날짜가 들어 있으면 그 달부터 보여준다
	if (document.rf.checkIn.value != "") {
		calYear = Number(document.rf.checkIn.value.substring(0, 4));
		calMonth = Number(document.rf.checkIn.value.substring(5, 7));
	}

	// 한 달짜리 달력(HTML 문자열) 만들기
	function monthHtml(y, m) {
		var f = document.rf;
		// 화면 언어가 영어면 달력 글자도 영어로 (달력은 날짜를 누를 때마다 다시 그려서 번역 스크립트가 못 바꿈)
		var title = isEn ? MONTHS[m - 1] + " " + y : y + "년 " + m + "월";
		var html = '<div class="cal-month"><div class="cal-title">' + title + '</div><div class="cal-grid">';
		for (var w = 0; w < 7; w++) html += '<span class="wk">' + WEEK[w] + '</span>';
		var firstDay = new Date(y, m - 1, 1).getDay();   // 1일이 무슨 요일인지 (0 = 일요일)
		var lastDate = new Date(y, m, 0).getDate();       // 그 달의 마지막 날
		for (var i = 0; i < firstDay; i++) html += '<span></span>';
		for (var d = 1; d <= lastDate; d++) {
			var day = dateStr(y, m, d);
			var cls = "day";
			if (day < todayStr) cls += " past";
			else if (isBooked(day)) cls += " booked";
			if (day == f.checkIn.value || day == f.checkOut.value) cls += " pick";
			else if (f.checkIn.value != "" && f.checkOut.value != "" && day > f.checkIn.value && day < f.checkOut.value) cls += " sel";
			html += '<button type="button" class="' + cls + '" data-day="' + day + '" onclick="pickDay(this.dataset.day)"'
					+ (day < todayStr ? ' disabled' : '') + '>' + d + '</button>';
		}
		return html + '</div></div>';
	}

	// 지금 달 + 다음 달 두 개를 그린다
	function drawCalendar() {
		var y2 = calMonth == 12 ? calYear + 1 : calYear;
		var m2 = calMonth == 12 ? 1 : calMonth + 1;
		document.getElementById("calendar").innerHTML = monthHtml(calYear, calMonth) + monthHtml(y2, m2);
	}

	function moveMonth(n) {
		calMonth += n;
		if (calMonth < 1)  { calMonth = 12; calYear--; }
		if (calMonth > 12) { calMonth = 1;  calYear++; }
		drawCalendar();
	}

	// 달력에서 날짜를 눌렀을 때 : 첫 번째는 체크인, 두 번째는 체크아웃
	function pickDay(day) {
		var f = document.rf;
		var choosingOut = f.checkIn.value != "" && f.checkOut.value == "" && day > f.checkIn.value;
		if (choosingOut) {
			if (!hasFreeRoom(f.checkIn.value, day)) {
				alert("선택한 기간 동안 계속 비어 있는 방이 없습니다. 다른 날짜를 골라 주세요.");
				return;
			}
			f.checkOut.value = day;
		} else {
			if (isBooked(day)) {
				alert("이 객실 유형은 그 날 모두 예약되었습니다.");
				return;
			}
			f.checkIn.value = day;   // 체크인부터 다시 고르기
			f.checkOut.value = "";
		}
		f.rpRefresh();   // 오른쪽 체크인·체크아웃 칸 글자도 바꾸기 (→ rangechange 로 달력·금액도 다시 그림)
	}

	// 오른쪽 예약 폼의 기간 선택 달력(js/rangePicker.js)과 연결
	//   마감된 날은 체크인으로 못 고르고, 그 기간 계속 빈 방이 없으면 체크아웃으로 못 고르게 (왼쪽 달력과 같은 검사)
	document.rf.rpBlocked = isBooked;
	document.rf.rpRangeOk = hasFreeRoom;
	// 달력에서 날짜가 바뀌면 왼쪽 예약 현황 달력과 예상 금액을 다시 그린다
	document.rf.addEventListener("rangechange", function () {
		calc();
		drawCalendar();
	});

	var minPrice = ${type.minPrice};      // 가장 싼 전망의 1박 요금 (할인가 + 전망 요금)
	var capacity = ${room.capacity};
	var baseGuests = ${room.baseGuests};  // 기준 인원
	var extraPrice = ${room.extraPrice};  // 기준 인원을 넘는 1명당 1박 추가 요금

	// 인원에 따른 1박 요금 (가장 싼 전망 기준, Room.getNightPrice 와 같은 계산)
	//   어린이는 인원 추가 요금이 없으므로 성인 수(adults)로 계산한다
	function nightPrice(adults) {
		var extraGuests = adults - baseGuests;
		if (extraGuests < 0) extraGuests = 0;
		return minPrice + extraGuests * extraPrice;
	}

	// 날짜를 고르면 "몇 박 x 가격" 예상 금액을 보여준다 (전망·조식·쿠폰은 결제 화면에서 계산)
	function calc() {
		var f = document.rf;
		if (f.checkIn.value == "" || f.checkOut.value == "") return;
		var nights = (new Date(f.checkOut.value) - new Date(f.checkIn.value)) / (1000 * 60 * 60 * 24);
		var box = document.getElementById("estimate");
		if (nights <= 0) {
			box.innerHTML = "체크아웃은 체크인 다음 날 이후여야 합니다.";
			return;
		}
		if (!hasFreeRoom(f.checkIn.value, f.checkOut.value)) {
			box.innerHTML = "<b>SOLD OUT</b><br>선택한 기간에 남은 방이 없습니다. 달력에서 다른 날짜를 골라 주세요.";
			return;
		}
		var adults = Number(f.guests.value) - Number(f.children.value);   // 총 인원 - 어린이
		var price = nightPrice(adults);
		var text = nights + "박 × " + price.toLocaleString() + "원~";
		if (price > minPrice) {
			text += "<br><span class='muted'>(기본 " + minPrice.toLocaleString() + "원 + 추가 " + (adults - baseGuests)
					+ "명 × " + extraPrice.toLocaleString() + "원)</span>";
		}
		box.innerHTML = text + "<br>예상 금액 <b>" + (nights * price).toLocaleString() + "원부터</b>"
				+ "<br><span class='muted'>전망·조식에 따라 달라집니다</span>";
	}

	function checkForm(f) {
		if (f.checkIn.value == "" || f.checkOut.value == "") {
			alert("체크인과 체크아웃 날짜를 선택하세요.");
			return false;
		}
		if (f.checkIn.value >= f.checkOut.value) {
			alert("체크아웃은 체크인 다음 날 이후여야 합니다.");
			return false;
		}
		if (!hasFreeRoom(f.checkIn.value, f.checkOut.value)) {
			alert("선택한 기간에 남은 방이 없습니다.");
			return false;
		}
		if (f.guests.value < 1 || f.guests.value > capacity) {
			alert("인원은 1명 ~ " + capacity + "명까지 가능합니다.");
			return false;
		}
		return true;
	}
	calc();   // 목록에서 날짜를 가지고 왔으면 바로 계산
	drawCalendar();
</script>
<script src="<%= ctx %>/js/rangePicker.js?v=4"></script>
<script src="<%= ctx %>/js/guestPicker.js?v=2"></script>
<%@ include file="/inc/footer.jsp" %>
