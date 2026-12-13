<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*,java.util.*,my.util.*,my.dao.*,my.model.*" %>
<%@ taglib prefix="c" uri="http://java.sun.com/jsp/jstl/core" %>
<%@ taglib prefix="fmt" uri="http://java.sun.com/jsp/jstl/fmt" %>
<%-- 방 먼저 고르는 흐름 : 그 유형의 달력 팝업 내용 (roomPopup.js 가 불러옴) --%>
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
			bookedList = new ReservationDao().selectBookedByType(conn, roomType);   // 이 유형 방들의 앞으로 예약
		}
	} finally {
		JdbcUtil.close(conn);
	}

	if (type == null) {
		out.println("<div class='empty'>객실 정보를 찾을 수 없습니다.</div>");
		return;
	}
	Room room = type.getRoom();

	// 전망을 골랐으면 그 전망의 방만으로 마감일 계산
	String prefView = request.getParameter("prefView");
	if (prefView == null || !type.hasView(prefView)) {
		prefView = "";
	}
	if (!prefView.equals("")) {
		List<Room> viewRooms = new ArrayList<Room>();
		for (Room r : roomsOfType) {
			if (prefView.equals(r.getViewType())) {
				viewRooms.add(r);
			}
		}
		roomsOfType = viewRooms;
	}
	int startPrice = prefView.equals("") ? type.getMinPrice() : room.getSalePrice() + room.viewPriceOf(prefView);   // 예상 금액 기준

	// 인원 고를 수 있는 최대치 = 이 유형 방 중 제일 큰 방
	int maxGuests = 1;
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
<c:set var="prefView" value="<%= prefView %>"/>
<c:set var="startPrice" value="<%= startPrice %>"/>
<c:set var="defaultGuests" value="<%= defaultGuests %>"/>
<c:set var="ctx" value="${pageContext.request.contextPath}"/>

<%-- 방 목록이랑 예약 기간을 JSON 으로 넘겨서 스크립트가 날짜마다 마감인지 계산 --%>
<script type="application/json" id="tcData">
{
	"rooms": [<c:forEach var="r" items="${roomsOfType}" varStatus="st">{"id": ${r.roomId}, "cap": ${r.capacity}}<c:if test="${not st.last}">, </c:if></c:forEach>],
	"booked": [<c:forEach var="b" items="${bookedList}" varStatus="st">{"roomId": ${b.roomId}, "checkIn": "${b.checkIn}", "checkOut": "${b.checkOut}"}<c:if test="${not st.last}">, </c:if></c:forEach>],
	"minPrice": ${startPrice},
	"baseGuests": ${room.baseGuests},
	"extraPrice": ${room.extraPrice},
	"maxGuests": ${maxGuests},
	"en": ${sessionScope.LANG == 'en'}
}
</script>

<form id="tcForm" action="${ctx}/reserve/payForm.jsp" method="get">
	<input type="hidden" name="roomType" value="<c:out value='${type.roomType}'/>">
	<input type="hidden" name="checkIn" value="">   <%-- 달력에서 고르면 채워짐 --%>
	<input type="hidden" name="checkOut" value="">
	<input type="hidden" name="prefView" value="${prefView}">

	<div class="tc-body">
		<span class="eyebrow">RESERVATION<c:if test="${not empty prefView}"> · STEP 2</c:if></span>
		<h2 class="ti-title" id="tiTitle"><c:out value="${type.roomType}"/><c:if test="${not empty prefView}"> <span class="tc-view">${prefView}</span></c:if> <span class="size">날짜 선택</span></h2>
		<c:if test="${empty prefView}"><p class="muted" style="margin:0;">체크인 날짜를 누른 뒤 체크아웃 날짜를 누르세요. 줄이 그어진 날은 이 객실 유형의 방이 모두 찬 날입니다.</p></c:if>
		<c:if test="${not empty prefView}"><p class="muted" style="margin:0;">체크인 날짜를 누른 뒤 체크아웃 날짜를 누르세요. 줄이 그어진 날은 이 전망의 방이 모두 찬 날입니다.</p></c:if>

		<div class="tc-top">
			<div class="guest-picker" data-guest-picker data-max="5" data-lang="${sessionScope.LANG == 'en' ? 'en' : 'ko'}"><span class="gp-label">인원</span><button type="button" class="gp-toggle gp-boxed">성인 ${defaultGuests}명</button><input type="hidden" name="guests" value="${defaultGuests}"><input type="hidden" name="children" value="0"></div>
			<div class="cal-nav">
				<button type="button" class="btn btn-small btn-line" id="tcPrev">‹ 이전</button>
				<button type="button" class="btn btn-small btn-line" id="tcNext">다음 ›</button>
			</div>
		</div>

		<div id="tcCalendar" class="calendar tc-calendar"></div>   <%-- 여기에 달력 그려짐 --%>
		<div class="cal-legend"><span class="c-free"></span>예약 가능 <span class="c-booked"></span>예약 마감 <span class="c-sel"></span>선택한 기간</div>
	</div>

	<div class="ti-foot">
		<button type="button" class="btn btn-line btn-small" id="tcBack">‹ 객실 정보</button>
		<div class="tc-summary" id="tcSummary"></div>
		<%-- 로그인 안 했으면 결제 대신 로그인 버튼 --%>
		<% if (loggedIn) { %>
			<input type="submit" class="btn btn-gold" id="tcSubmit" value="결제하기" disabled>
		<% } else { %>
			<a class="btn btn-gold" href="${ctx}/member/loginForm.jsp">로그인 후 예약하기</a>
			<button type="button" id="tcSubmit" hidden></button>
		<% } %>
	</div>
</form>
