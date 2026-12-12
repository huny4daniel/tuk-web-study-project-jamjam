<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*,java.util.*,my.util.*,my.dao.*,my.model.*" %>
<%@ include file="/inc/header.jsp" %>
<%
	String roomType = request.getParameter("roomType");

	Connection conn = ConnectionProvider.getConnection();
	RoomType type = null;
	List<Room> roomsOfType = null;
	List<Review> reviewList = null;
	List<Reservation> bookedList = null;
	try {
		RoomDao roomDao = new RoomDao();
		// 예전 링크처럼 roomId 로 들어오면 그 방의 유형으로
		String roomIdStr = request.getParameter("roomId");
		if ((roomType == null || roomType.equals("")) && roomIdStr != null) {
			try {
				Room one = roomDao.selectById(conn, Integer.parseInt(roomIdStr));
				roomType = one == null ? null : one.getRoomType();
			} catch (NumberFormatException e) {
			}
		}
		if (roomType != null) {
			type = roomDao.selectType(conn, roomType, null, null, 1);
			roomsOfType = roomDao.selectByType(conn, roomType);
			reviewList = new ReviewDao().selectByRoomType(conn, roomType);
			bookedList = new ReservationDao().selectBookedByType(conn, roomType);   // 달력에 마감 표시할 예약들
		}
	} finally {
		JdbcUtil.close(conn);
	}

	if (type == null) {
		out.println("<script>alert('없는 객실입니다.'); location.href='roomList.jsp';</script>");
		return;
	}
	Room room = type.getRoom();
	String[] amenityList = room.getAmenities() == null ? new String[0] : room.getAmenities().split(",");
	// 전망별 1박 가격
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
	// 목록에서 넘어온 인원 그대로
	int selGuests = 1;
	try {
		selGuests = Integer.parseInt(request.getParameter("guests"));
	} catch (Exception e) {
	}
	int selChildren = 0;
	try {
		selChildren = Integer.parseInt(request.getParameter("children"));
	} catch (Exception e) {
	}
	if (selChildren < 0 || selChildren >= selGuests) selChildren = 0;
%>
<c:set var="selGuests" value="<%= selGuests %>"/>
<c:set var="selChildren" value="<%= selChildren %>"/>

<div class="container">
	<p><a class="muted" href="javascript:history.back()">← 이전 화면으로</a></p>
	<div class="detail">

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

			<section class="group">
				<div class="group-head">
					<h3>예약 현황</h3>
					<span class="desc">체크인 날짜를 누른 뒤 체크아웃 날짜를 누르세요. 줄이 그어진 날은 이 객실 유형의 방이 모두 찬 날입니다.</span>
				</div>
				<%-- 두 달 달력 --%>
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

				<form name="rf" action="../reserve/payForm.jsp" method="get" onsubmit="return checkForm(this)" data-range-picker data-short="yes" data-lang="${sessionScope.LANG == 'en' ? 'en' : 'ko'}">
					<input type="hidden" name="roomType" value="<c:out value='${type.roomType}'/>">
					<div class="dates">
						<p><label for="checkInText">체크인</label><input type="text" id="checkInText" class="rp-in" readonly inputmode="none" autocomplete="off" placeholder="날짜 선택"><input type="hidden" name="checkIn" value="<c:out value='${param.checkIn}'/>"></p>
						<p><label for="checkOutText">체크아웃</label><input type="text" id="checkOutText" class="rp-out" readonly inputmode="none" autocomplete="off" placeholder="날짜 선택"><input type="hidden" name="checkOut" value="<c:out value='${param.checkOut}'/>"></p>
						<div class="range-picker" hidden></div>
					</div>
					<div class="guest-picker" data-guest-picker data-max="5"><label for="guestsText">인원 (이 객실 최대 ${room.capacity}명)</label><button type="button" id="guestsText" class="gp-toggle gp-boxed">성인 ${selGuests - selChildren}명</button><input type="hidden" name="guests" value="${selGuests}" onchange="calc()"><input type="hidden" name="children" value="${selChildren}"></div>
					<div class="estimate" id="estimate">날짜를 선택하면 예상 금액이 표시됩니다.</div>
					<%-- 로그인 안 했으면 예약 대신 로그인 --%>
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
	// 이 유형 방 번호들이랑 앞으로 예약 (JSTL 로 JS 배열 만들기)
	var ROOM_IDS = [ <c:forEach var="r" items="${roomsOfType}" varStatus="st">${r.roomId}<c:if test="${not st.last}">, </c:if></c:forEach> ];
	var booked = [
		<c:forEach var="b" items="${bookedList}">{ roomId: ${b.roomId}, checkIn: "${b.checkIn}", checkOut: "${b.checkOut}" },</c:forEach>
	];

	// 그 방이 그 기간에 예약돼 있는지 (예약 겹침 조건이랑 같음)
	function roomBusy(roomId, checkIn, checkOut) {
		for (var i = 0; i < booked.length; i++) {
			if (booked[i].roomId == roomId && booked[i].checkIn < checkOut && booked[i].checkOut > checkIn) return true;
		}
		return false;
	}

	// 방 하나라도 비어 있으면 예약 가능
	function hasFreeRoom(checkIn, checkOut) {
		for (var i = 0; i < ROOM_IDS.length; i++) {
			if (!roomBusy(ROOM_IDS[i], checkIn, checkOut)) return true;
		}
		return false;
	}

	function dateStr(y, m, d) {
		return y + "-" + (m < 10 ? "0" + m : m) + "-" + (d < 10 ? "0" + d : d);
	}
	function nextDay(day) {
		var d = new Date(Number(day.substring(0, 4)), Number(day.substring(5, 7)) - 1, Number(day.substring(8, 10)) + 1);
		return dateStr(d.getFullYear(), d.getMonth() + 1, d.getDate());
	}

	// 그 날 하룻밤 묵을 방이 없으면 마감
	function isBooked(day) {
		return !hasFreeRoom(day, nextDay(day));
	}

	var isEn = ${sessionScope.LANG == 'en'};
	var WEEK = isEn ? ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"] : ["일", "월", "화", "수", "목", "금", "토"];
	var MONTHS = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"];

	var now = new Date();
	var todayStr = dateStr(now.getFullYear(), now.getMonth() + 1, now.getDate());
	var calYear = now.getFullYear();
	var calMonth = now.getMonth() + 1;

	// 날짜 들고 들어왔으면 그 달부터
	if (document.rf.checkIn.value != "") {
		calYear = Number(document.rf.checkIn.value.substring(0, 4));
		calMonth = Number(document.rf.checkIn.value.substring(5, 7));
	}

	// 한 달 칸 그리기
	function monthHtml(y, m) {
		var f = document.rf;
		var title = isEn ? MONTHS[m - 1] + " " + y : y + "년 " + m + "월";
		var html = '<div class="cal-month"><div class="cal-title">' + title + '</div><div class="cal-grid">';
		for (var w = 0; w < 7; w++) html += '<span class="wk">' + WEEK[w] + '</span>';
		var firstDay = new Date(y, m - 1, 1).getDay();
		var lastDate = new Date(y, m, 0).getDate();
		for (var i = 0; i < firstDay; i++) html += '<span></span>';   // 1일 앞 빈칸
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

	function drawCalendar() {
		// 이번 달 + 다음 달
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

	// 첫 클릭은 체크인, 두 번째는 체크아웃
	function pickDay(day) {
		var f = document.rf;
		var choosingOut = f.checkIn.value != "" && f.checkOut.value == "" && day > f.checkIn.value;
		if (choosingOut) {
			if (!hasFreeRoom(f.checkIn.value, day)) {   // 중간에 마감된 날 끼면 안 됨
				alert(isEn ? "No room stays free for the whole period. Please choose other dates." : "선택한 기간 동안 계속 비어 있는 방이 없습니다. 다른 날짜를 골라 주세요.");
				return;
			}
			f.checkOut.value = day;
		} else {
			if (isBooked(day)) {
				alert(isEn ? "This room type is fully booked on that date." : "이 객실 유형은 그 날 모두 예약되었습니다.");
				return;
			}
			f.checkIn.value = day;
			f.checkOut.value = "";
		}
		f.rpRefresh();
	}

	// 위쪽 날짜 칸(rangePicker)이랑 아래 달력이 같은 규칙 쓰게
	document.rf.rpBlocked = isBooked;
	document.rf.rpRangeOk = hasFreeRoom;
	document.rf.addEventListener("rangechange", function () {
		calc();
		drawCalendar();
	});

	var minPrice = ${type.minPrice};
	var capacity = ${room.capacity};
	var baseGuests = ${room.baseGuests};
	var extraPrice = ${room.extraPrice};

	// 1박 요금 (Room.getNightPrice 랑 같은 계산)
	function nightPrice(adults) {
		var extraGuests = adults - baseGuests;
		if (extraGuests < 0) extraGuests = 0;
		return minPrice + extraGuests * extraPrice;
	}

	// 예상 금액 표시
	function calc() {
		var f = document.rf;
		if (f.checkIn.value == "" || f.checkOut.value == "") return;
		var nights = (new Date(f.checkOut.value) - new Date(f.checkIn.value)) / (1000 * 60 * 60 * 24);   // 박 수
		var box = document.getElementById("estimate");
		if (nights <= 0) {
			box.innerHTML = isEn ? "Check-out must be after check-in." : "체크아웃은 체크인 다음 날 이후여야 합니다.";
			return;
		}
		if (!hasFreeRoom(f.checkIn.value, f.checkOut.value)) {
			box.innerHTML = "<b>SOLD OUT</b><br>" + (isEn ? "No rooms are left for the selected dates. Please choose other dates on the calendar."
					: "선택한 기간에 남은 방이 없습니다. 달력에서 다른 날짜를 골라 주세요.");
			return;
		}
		var adults = Number(f.guests.value) - Number(f.children.value);
		var price = nightPrice(adults);
		// 영어 화면은 나중에 바뀌는 글자라 번역이 안 거치므로 여기서 직접 영어로
		if (isEn) {
			var text = nights + " night(s) × KRW " + price.toLocaleString() + "~";
			if (price > minPrice) {
				text += "<br><span class='muted'>(base KRW " + minPrice.toLocaleString() + " + " + (adults - baseGuests)
						+ " extra × KRW " + extraPrice.toLocaleString() + ")</span>";
			}
			box.innerHTML = text + "<br>Estimated total <b>from KRW " + (nights * price).toLocaleString() + "</b>"
					+ "<br><span class='muted'>Varies with view and breakfast</span>";
			return;
		}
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
			alert(isEn ? "Select check-in and check-out dates." : "체크인과 체크아웃 날짜를 선택하세요.");
			return false;
		}
		if (f.checkIn.value >= f.checkOut.value) {
			alert(isEn ? "Check-out must be after check-in." : "체크아웃은 체크인 다음 날 이후여야 합니다.");
			return false;
		}
		if (!hasFreeRoom(f.checkIn.value, f.checkOut.value)) {
			alert(isEn ? "No rooms are left for the selected period." : "선택한 기간에 남은 방이 없습니다.");
			return false;
		}
		if (f.guests.value < 1 || f.guests.value > capacity) {
			alert(isEn ? "Guests must be between 1 and " + capacity + "." : "인원은 1명 ~ " + capacity + "명까지 가능합니다.");
			return false;
		}
		return true;
	}
	calc();
	drawCalendar();
</script>
<script src="<%= ctx %>/js/rangePicker.js?v=4"></script>
<script src="<%= ctx %>/js/guestPicker.js?v=2"></script>
<%@ include file="/inc/footer.jsp" %>
