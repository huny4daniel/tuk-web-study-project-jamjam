<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*,java.util.*,java.time.LocalDate,my.util.*,my.dao.*,my.model.*" %>
<%@ include file="/inc/header.jsp" %>
<%--
	객실 예약 ② 객실 유형 고르기 (메인에서 날짜·인원 검색 → 여기 → 결제 화면)
	호실 하나하나가 아니라 객실 유형별로 보여준다. 필터·정렬 없이 날짜와 인원만으로 찾는다.
	유형을 누르면 팝업(room/typeInfo.jsp)으로 전망별 사진·편의시설·리뷰를 보여주고,
	팝업의 [예약하기]를 누르면 결제 화면으로 가고, 거기서 전망·조식 옵션을 고르면 남은 방이 자동 배정된다.
	날짜·인원이 없거나 잘못 들어오면 오늘 ~ 내일, 2명으로 보여준다.
--%>
<%
	LocalDate today = LocalDate.now();
	LocalDate inDate = today, outDate = today.plusDays(1);
	try {
		inDate = LocalDate.parse(request.getParameter("checkIn"));
		outDate = LocalDate.parse(request.getParameter("checkOut"));
	} catch (Exception e) {
		// 날짜를 안 넣었거나 형식이 틀리면 기본값 그대로
	}
	if (inDate.isBefore(today)) inDate = today;
	if (!outDate.isAfter(inDate)) outDate = inDate.plusDays(1);

	int guests = 2;
	try {
		guests = Integer.parseInt(request.getParameter("guests"));
	} catch (Exception e) {
		// 기본 2명
	}
	if (guests < 1) guests = 1;
	if (guests > 5) guests = 5;   // 인원 선택은 모든 화면에서 최대 5명 (성인 + 어린이)
	// 그중 어린이 수 (없거나 잘못되면 0, 성인이 1명은 남도록)
	int children = 0;
	try {
		children = Integer.parseInt(request.getParameter("children"));
	} catch (Exception e) {
		// 기본 0명
	}
	if (children < 0 || children >= guests) children = 0;

	String checkIn = inDate.toString();
	String checkOut = outDate.toString();
	long nights = java.time.temporal.ChronoUnit.DAYS.between(inDate, outDate);

	Connection conn = ConnectionProvider.getConnection();
	List<RoomType> typeList = null;
	try {
		typeList = new RoomDao().selectTypes(conn, checkIn, checkOut, guests);
	} finally {
		JdbcUtil.close(conn);
	}
	// 남은 방이 있는 유형 먼저, 그 안에서는 1박 요금이 낮은 순
	typeList = RoomType.sortForList(typeList);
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

<div class="container">
	<span class="eyebrow">ROOMS</span>
	<h2 class="page-title">객실 예약</h2>
	<p class="page-sub">객실 유형을 고르면 결제 화면에서 전망과 조식을 선택합니다.</p>

	<!-- 날짜 · 인원 (메인 화면 검색과 같은 칸)
	     체크인·체크아웃 칸을 누르면 메인과 같은 기간 선택 달력(js/rangePicker.js)이 열린다. 칸은 readonly, 실제 값은 hidden 칸 -->
	<form class="search-bar in-page" action="roomList.jsp" method="get" onsubmit="return checkDate(this)" data-range-picker data-short="yes" data-lang="${sessionScope.LANG == 'en' ? 'en' : 'ko'}">
		<div class="field"><label for="checkInText">체크인</label><input type="text" id="checkInText" class="rp-in" readonly inputmode="none" autocomplete="off" placeholder="날짜 선택"><input type="hidden" name="checkIn" value="${checkIn}"></div>
		<div class="field"><label for="checkOutText">체크아웃</label><input type="text" id="checkOutText" class="rp-out" readonly inputmode="none" autocomplete="off" placeholder="날짜 선택"><input type="hidden" name="checkOut" value="${checkOut}"></div>
		<%-- 인원 : 칸을 누르면 [−] [+] 패널(js/guestPicker.js)이 열린다. 실제 값은 hidden 칸 --%>
		<div class="field guest-picker" data-guest-picker data-max="5"><label for="guestsText">인원</label><button type="button" id="guestsText" class="gp-toggle">성인 ${guests - children}명</button><input type="hidden" name="guests" value="${guests}"><input type="hidden" name="children" value="${children}"></div>
		<input type="submit" class="btn btn-gold" value="다시 검색">
		<div class="range-picker" hidden></div>
	</form>

	<div class="list-top">
		<b>${checkIn} ~ ${checkOut}</b> (${nights}박) · ${guests}명<c:if test="${children > 0}"> (어린이 ${children}명)</c:if> · 예약 가능한 객실 유형 <b>${freeTypeCount}</b>개
	</div>

	<c:if test="${empty typeList}">
		<div class="empty">${guests}명이 묵을 수 있는 객실이 없습니다. 인원을 바꿔 보세요.</div>
	</c:if>

	<%-- 카드를 누르면 바로 이동하지 않고 아래 팝업에 객실 정보를 띄운다 (팝업의 [예약하기] → 카드 주소로 이동) --%>
	<div class="cards" data-type-popup="pay">
		<c:forEach var="type" items="${typeList}">
			<%-- 남은 방이 있으면 결제 화면으로, 다 찼으면 객실 상세(예약 달력)로 --%>
			<c:set var="cardHref" value="${pageContext.request.contextPath}${type.soldOut ? '/room/roomDetail.jsp' : '/reserve/payForm.jsp'}?roomType=${type.room.typeParam}&checkIn=${checkIn}&checkOut=${checkOut}&guests=${guests}&children=${children}"/>
			<c:set var="cardNote"><c:if test="${type.soldOut}">예약 마감</c:if><c:if test="${not type.soldOut}">남은 객실 ${type.freeCount}실</c:if></c:set>
			<%@ include file="/inc/typeCard.jsp" %>
		</c:forEach>
	</div>
</div>

<%@ include file="/inc/typeModal.jsp" %>

<script>
	// 체크아웃 자동 맞춤(체크인 다음 날)과 지난 날 막기는 기간 선택 달력(js/rangePicker.js)이 한다
	function checkDate(f) {
		if (f.checkIn.value == "" || f.checkOut.value == "") {
			alert("체크인과 체크아웃 날짜를 모두 선택하세요.");
			return false;
		}
		if (f.checkIn.value >= f.checkOut.value) {
			alert("체크아웃은 체크인 다음 날 이후여야 합니다.");
			return false;
		}
		return true;
	}
</script>
<script src="<%= ctx %>/js/rangePicker.js?v=4"></script>
<script src="<%= ctx %>/js/guestPicker.js?v=2"></script>
<%@ include file="/inc/footer.jsp" %>
