<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*,java.util.*,my.util.*,my.dao.*,my.model.*" %>
<%@ taglib prefix="c" uri="http://java.sun.com/jsp/jstl/core" %>
<%@ taglib prefix="fmt" uri="http://java.sun.com/jsp/jstl/fmt" %>
<%--
	객실 유형 팝업의 2단계 : 큰 달력으로 날짜 고르기 (메인 인기 객실 팝업의 [예약하기] 를 누르면 불러옴)
	주소 : typeCalendar.jsp?roomType=디럭스
	날짜를 고르고 [결제하기] → reserve/payForm.jsp?roomType=..&checkIn=..&checkOut=..&guests=..
	달력 그리기·날짜 고르기 스크립트는 js/roomPopup.js 의 startCalendar() (fetch 로 넣은 HTML 안의 <script> 는 실행되지 않음)
	방 목록과 예약된 기간은 아래 <script type="application/json"> 에 JSON 으로 넣어 두고 스크립트가 읽는다.
--%>
<%
	String roomType = request.getParameter("roomType");

	Connection conn = ConnectionProvider.getConnection();
	RoomType type = null;
	List<Room> roomsOfType = null;
	List<Reservation> bookedList = null;
	try {
		RoomDao roomDao = new RoomDao();
		if (roomType != null && !roomType.equals("")) {
			type = roomDao.selectType(conn, roomType, null, null, 1);
			roomsOfType = roomDao.selectByType(conn, roomType);
			bookedList = new ReservationDao().selectBookedByType(conn, roomType);
		}
	} finally {
		JdbcUtil.close(conn);
	}

	if (type == null) {
		out.println("<div class='empty'>객실 정보를 찾을 수 없습니다.</div>");
		return;
	}
	Room room = type.getRoom();
	// 인원 선택은 모든 화면에서 1 ~ 5명. 이 유형의 최대 인원보다 많이 고르면 달력이 전부 마감으로 보이고 안내 문구가 나온다
	int maxGuests = 1;   // 이 유형에서 가장 많이 묵을 수 있는 인원
	for (Room r : roomsOfType) {
		maxGuests = Math.max(maxGuests, r.getCapacity());
	}
	int defaultGuests = Math.min(room.getBaseGuests(), maxGuests);
	boolean loggedIn = session.getAttribute("LOGIN") != null;
%>
<c:set var="type" value="<%= type %>"/>
<c:set var="room" value="<%= room %>"/>
<c:set var="roomsOfType" value="<%= roomsOfType %>"/>
<c:set var="bookedList" value="<%= bookedList %>"/>
<c:set var="maxGuests" value="<%= maxGuests %>"/>
<c:set var="defaultGuests" value="<%= defaultGuests %>"/>
<c:set var="ctx" value="${pageContext.request.contextPath}"/>

<script type="application/json" id="tcData">
{
	"rooms": [<c:forEach var="r" items="${roomsOfType}" varStatus="st">{"id": ${r.roomId}, "cap": ${r.capacity}}<c:if test="${not st.last}">, </c:if></c:forEach>],
	"booked": [<c:forEach var="b" items="${bookedList}" varStatus="st">{"roomId": ${b.roomId}, "checkIn": "${b.checkIn}", "checkOut": "${b.checkOut}"}<c:if test="${not st.last}">, </c:if></c:forEach>],
	"minPrice": ${type.minPrice},
	"baseGuests": ${room.baseGuests},
	"extraPrice": ${room.extraPrice},
	"maxGuests": ${maxGuests},
	"en": ${sessionScope.LANG == 'en'}
}
</script>

<form id="tcForm" action="${ctx}/reserve/payForm.jsp" method="get">
	<input type="hidden" name="roomType" value="<c:out value='${type.roomType}'/>">
	<input type="hidden" name="checkIn" value="">
	<input type="hidden" name="checkOut" value="">
	<%-- 팝업에서 고른 전망 → 결제 화면에서 기본 선택 --%>
	<input type="hidden" name="prefView" value="<c:out value='${param.prefView}'/>">

	<div class="tc-body">
		<span class="eyebrow">RESERVATION</span>
		<h2 class="ti-title" id="tiTitle"><c:out value="${type.roomType}"/> <span class="size">날짜 선택</span></h2>
		<p class="muted" style="margin:0;">체크인 날짜를 누른 뒤 체크아웃 날짜를 누르세요. 줄이 그어진 날은 이 객실 유형의 방이 모두 찬 날입니다.</p>

		<div class="tc-top">
			<%-- 인원 : [−] [+] 패널 (js/guestPicker.js, 팝업 HTML 을 넣은 뒤 roomPopup.js 가 setupGuestPickers 로 연결) --%>
			<div class="guest-picker" data-guest-picker data-max="5" data-lang="${sessionScope.LANG == 'en' ? 'en' : 'ko'}"><span class="gp-label">인원</span><button type="button" class="gp-toggle gp-boxed">성인 ${defaultGuests}명</button><input type="hidden" name="guests" value="${defaultGuests}"><input type="hidden" name="children" value="0"></div>
			<div class="cal-nav">
				<button type="button" class="btn btn-small btn-line" id="tcPrev">‹ 이전</button>
				<button type="button" class="btn btn-small btn-line" id="tcNext">다음 ›</button>
			</div>
		</div>

		<div id="tcCalendar" class="calendar tc-calendar"></div>
		<div class="cal-legend"><span class="c-free"></span>예약 가능 <span class="c-booked"></span>예약 마감 <span class="c-sel"></span>선택한 기간</div>
	</div>

	<!-- 아래 고정 줄 : 왼쪽 [객실 정보] · 고른 기간, 오른쪽 [결제하기] -->
	<div class="ti-foot">
		<button type="button" class="btn btn-line btn-small" id="tcBack">‹ 객실 정보</button>
		<div class="tc-summary" id="tcSummary"></div>
		<% if (loggedIn) { %>
			<input type="submit" class="btn btn-gold" id="tcSubmit" value="결제하기" disabled>
		<% } else { %>
			<a class="btn btn-gold" href="${ctx}/member/loginForm.jsp">로그인 후 예약하기</a>
			<button type="button" id="tcSubmit" hidden></button>
		<% } %>
	</div>
</form>
