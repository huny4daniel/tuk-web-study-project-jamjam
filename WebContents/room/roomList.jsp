<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*,java.util.*,java.time.LocalDate,my.util.*,my.dao.*,my.model.*" %>
<%@ include file="/inc/header.jsp" %>
<%
	// 날짜 없거나 이상하면 오늘~내일로
	LocalDate today = LocalDate.now();
	LocalDate inDate = today, outDate = today.plusDays(1);
	try {
		inDate = LocalDate.parse(request.getParameter("checkIn"));
		outDate = LocalDate.parse(request.getParameter("checkOut"));
	} catch (Exception e) {
	}
	if (inDate.isBefore(today)) inDate = today;   // 지난 날짜 막기
	if (!outDate.isAfter(inDate)) outDate = inDate.plusDays(1);

	// 인원은 1~5명, 어린이는 성인보다 적게
	int guests = 2;
	try {
		guests = Integer.parseInt(request.getParameter("guests"));
	} catch (Exception e) {
	}
	if (guests < 1) guests = 1;
	if (guests > 5) guests = 5;
	int children = 0;
	try {
		children = Integer.parseInt(request.getParameter("children"));
	} catch (Exception e) {
	}
	if (children < 0 || children >= guests) children = 0;

	// 정렬은 정해둔 값만 받음 (SQL 에 붙이니까)
	String sort = "price";
	for (String allowed : RoomType.SORTS) {
		if (allowed.equals(request.getParameter("sort"))) {
			sort = allowed;
		}
	}

	String checkIn = inDate.toString();
	String checkOut = outDate.toString();
	long nights = java.time.temporal.ChronoUnit.DAYS.between(inDate, outDate);

	Connection conn = ConnectionProvider.getConnection();
	List<RoomType> typeList = null;
	try {
		typeList = new RoomDao().selectTypes(conn, checkIn, checkOut, guests);   // 유형별로 묶고 남은 방 수까지
	} finally {
		JdbcUtil.close(conn);
	}
	typeList = RoomType.sortForList(typeList, sort);   // 마감된 건 뒤로
	int freeTypeCount = 0;
	for (RoomType t : typeList) {
		if (!t.isSoldOut()) freeTypeCount++;
	}
%>
<c:set var="typeList" value="<%= typeList %>"/>
<c:set var="checkIn" value="<%= checkIn %>"/>
<c:set var="checkOut" value="<%= checkOut %>"/>
<c:set var="guests" value="<%= guests %>"/>
<c:set var="children" value="<%= children %>"/>
<c:set var="nights" value="<%= nights %>"/>
<c:set var="freeTypeCount" value="<%= freeTypeCount %>"/>
<c:set var="sort" value="<%= sort %>"/>

<div class="container">
	<span class="eyebrow">ROOMS</span>
	<h2 class="page-title">객실 예약</h2>
	<p class="page-sub">객실 유형을 고르면 결제 화면에서 전망과 조식을 선택합니다.</p>

	<%-- 날짜 먼저 고르는 흐름 : 기간·인원 바꿔서 다시 검색 --%>
	<form class="search-bar in-page" action="roomList.jsp" method="get" onsubmit="return checkDate(this)" data-range-picker data-short="yes" data-lang="${sessionScope.LANG == 'en' ? 'en' : 'ko'}">
		<div class="field"><label for="checkInText">체크인</label><input type="text" id="checkInText" class="rp-in" readonly inputmode="none" autocomplete="off" placeholder="날짜 선택"><input type="hidden" name="checkIn" value="${checkIn}"></div>
		<div class="field"><label for="checkOutText">체크아웃</label><input type="text" id="checkOutText" class="rp-out" readonly inputmode="none" autocomplete="off" placeholder="날짜 선택"><input type="hidden" name="checkOut" value="${checkOut}"></div>
		<div class="field guest-picker" data-guest-picker data-max="5"><label for="guestsText">인원</label><button type="button" id="guestsText" class="gp-toggle">성인 ${guests - children}명</button><input type="hidden" name="guests" value="${guests}"><input type="hidden" name="children" value="${children}"></div>
		<input type="hidden" name="sort" value="${sort}">
		<input type="submit" class="btn btn-gold" value="다시 검색">
		<div class="range-picker" hidden></div>
	</form>

	<div class="list-top">
		<span><b>${checkIn} ~ ${checkOut}</b> (${nights}박) · ${guests}명<c:if test="${children > 0}"> (어린이 ${children}명)</c:if> · 예약 가능한 객실 유형 <b>${freeTypeCount}</b>개</span>
		<form class="sort-form" action="roomList.jsp" method="get">
			<input type="hidden" name="checkIn" value="${checkIn}">
			<input type="hidden" name="checkOut" value="${checkOut}">
			<input type="hidden" name="guests" value="${guests}">
			<input type="hidden" name="children" value="${children}">
			<label for="sortSelect">정렬</label>
			<select id="sortSelect" name="sort" onchange="this.form.submit()">   <%-- 고르면 바로 다시 검색 --%>
				<option value="price" ${sort == 'price' ? 'selected' : ''}>가격 낮은 순</option>
				<option value="priceDesc" ${sort == 'priceDesc' ? 'selected' : ''}>가격 높은 순</option>
				<option value="rating" ${sort == 'rating' ? 'selected' : ''}>평점 높은 순</option>
				<option value="popular" ${sort == 'popular' ? 'selected' : ''}>인기순 (예약 많은 순)</option>
			</select>
		</form>
	</div>

	<c:if test="${empty typeList}">
		<div class="empty">${guests}명이 묵을 수 있는 객실이 없습니다. 인원을 바꿔 보세요.</div>
	</c:if>

	<div class="cards" data-type-popup="pay">
		<c:forEach var="type" items="${typeList}">
			<%-- 남은 방 있으면 바로 결제 화면, 마감이면 객실 정보로 --%>
			<c:set var="cardHref" value="${pageContext.request.contextPath}${type.soldOut ? '/room/roomDetail.jsp' : '/reserve/payForm.jsp'}?roomType=${type.room.typeParam}&checkIn=${checkIn}&checkOut=${checkOut}&guests=${guests}&children=${children}"/>
			<c:set var="cardNote"><c:if test="${type.soldOut}">예약 마감</c:if><c:if test="${not type.soldOut}">남은 객실 ${type.freeCount}실</c:if></c:set>
			<%@ include file="/inc/typeCard.jsp" %>
		</c:forEach>
	</div>
</div>

<%@ include file="/inc/typeModal.jsp" %>

<script>
	function checkDate(f) {
		if (f.checkIn.value == "" || f.checkOut.value == "") {
			alert("체크인과 체크아웃 날짜를 모두 선택하세요.");
			return false;
		}
		if (f.checkIn.value >= f.checkOut.value) {   // 문자열 비교로 날짜 앞뒤 확인
			alert("체크아웃은 체크인 다음 날 이후여야 합니다.");
			return false;
		}
		return true;
	}
</script>
<script src="<%= ctx %>/js/rangePicker.js?v=4"></script>
<script src="<%= ctx %>/js/guestPicker.js?v=2"></script>
<%@ include file="/inc/footer.jsp" %>
