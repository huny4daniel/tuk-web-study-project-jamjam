<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*,java.util.*,java.time.LocalDate,my.util.*,my.dao.*,my.model.*" %>
<%@ taglib prefix="c" uri="http://java.sun.com/jsp/jstl/core" %>
<%@ taglib prefix="fmt" uri="http://java.sun.com/jsp/jstl/fmt" %>
<%-- 객실 정보 팝업 내용 (roomPopup.js 가 불러와서 띄움) --%>
<%
	String roomType = request.getParameter("roomType");

	// 날짜 있으면 전망별 남은 방까지 보여줌
	String checkIn = null, checkOut = null;
	try {
		checkIn = LocalDate.parse(request.getParameter("checkIn")).toString();
		checkOut = LocalDate.parse(request.getParameter("checkOut")).toString();
	} catch (Exception e) {
		checkIn = null;
		checkOut = null;
	}
	int guests = 1;
	try {
		guests = Integer.parseInt(request.getParameter("guests"));
	} catch (Exception e) {
	}

	Connection conn = ConnectionProvider.getConnection();
	RoomType type = null;
	List<Room> roomsOfType = null;
	List<Review> reviewList = null;
	try {
		RoomDao roomDao = new RoomDao();
		if (roomType != null && !roomType.equals("")) {
			type = roomDao.selectType(conn, roomType, checkIn, checkOut, guests);
			roomsOfType = roomDao.selectByType(conn, roomType);
			reviewList = new ReviewDao().selectByRoomType(conn, roomType);
		}
	} finally {
		JdbcUtil.close(conn);
	}

	if (type == null) {
		out.println("<div class='empty'>객실 정보를 찾을 수 없습니다.</div>");
		return;
	}
	Room room = type.getRoom();
	String[] amenityList = room.getAmenities() == null ? new String[0] : room.getAmenities().split(",");

	// 전망별 [이름, 사진 방 번호, 가격, 남은 방] 묶음
	List<String[]> viewList = new ArrayList<String[]>();
	for (String v : type.getViews()) {
		int photoRoomId = room.getRoomId();
		for (Room r : roomsOfType) {
			if (v.equals(r.getViewType())) {
				photoRoomId = r.getRoomId();
				break;
			}
		}
		viewList.add(new String[] {
			v,
			String.valueOf(photoRoomId),
			String.valueOf(room.getSalePrice() + room.viewPriceOf(v)),   // 전망 추가 요금 포함
			String.valueOf(type.freeCountOf(v))
		});
	}
	// 처음엔 남은 방 있는 전망 선택
	int selIndex = 0;
	if (checkIn != null && type.getFirstFreeView() != null) {
		selIndex = type.getViews().indexOf(type.getFirstFreeView());
	}
%>
<c:set var="type" value="<%= type %>"/>
<c:set var="room" value="<%= room %>"/>
<c:set var="viewList" value="<%= viewList %>"/>
<c:set var="selIndex" value="<%= selIndex %>"/>
<c:set var="amenityList" value="<%= amenityList %>"/>
<c:set var="reviewList" value="<%= reviewList %>"/>
<c:set var="hasDates" value="<%= checkIn != null %>"/>
<c:set var="breakfastPrice" value="<%= Room.BREAKFAST_PRICE %>"/>
<c:set var="ctx" value="${pageContext.request.contextPath}"/>

<div class="ti-gallery">
	<img class="ti-photo" id="tiPhoto" src="${ctx}/room/photo.jsp?roomId=${viewList[selIndex][1]}" alt="<c:out value='${type.roomType}'/> ${viewList[selIndex][0]}">
	<div class="ti-views">
		<%-- 전망 누르면 사진 바뀌고 그 전망으로 예약 --%>
		<c:forEach var="v" items="${viewList}" varStatus="st">
			<button type="button" class="ti-view ${st.index == selIndex ? 'on' : ''}" data-view="${v[0]}" data-src="${ctx}/room/photo.jsp?roomId=${v[1]}" onclick="showView(this)">
				<img src="${ctx}/room/photo.jsp?roomId=${v[1]}" alt="">
				<span class="name">${v[0]}</span>
				<span class="price"><fmt:formatNumber value="${v[2]}" pattern="#,###"/>원~</span>
				<c:if test="${hasDates}">
					<c:if test="${v[3] == '0'}"><span class="left none">마감</span></c:if>
					<c:if test="${v[3] != '0'}"><span class="left ${v[3] == '1' ? 'none' : ''}">남은 객실 ${v[3]}실</span></c:if>   <%-- 1실 남으면 강조 --%>
				</c:if>
			</button>
		</c:forEach>
	</div>
</div>

<div class="ti-body">
	<span class="eyebrow">ROOM TYPE · ${type.totalCount}실 운영</span>
	<h2 class="ti-title" id="tiTitle"><c:out value="${type.roomType}"/> <span class="size">${room.roomSize}평 · ${room.roomSizeM2}㎡</span></h2>
	<div class="ti-rating">
		<c:if test="${type.reviewCount == 0}"><span class="new">NEW</span> <span class="muted">아직 리뷰가 없는 객실입니다</span></c:if>
		<c:if test="${type.reviewCount > 0}"><span class="stars">★</span> <b><fmt:formatNumber value="${type.avgRating}" pattern="0.0"/></b> <span class="muted">· 리뷰 ${type.reviewCount}개 · 누적 예약 ${type.resCount}건</span></c:if>
	</div>

	<div class="ti-spec">
		<div>GUESTS<b>기준 ${room.baseGuests}인 / 최대 ${room.capacity}인</b></div>
		<div>BEDS<b>${room.bedLabel}</b></div>
		<div>VIEW<b>${type.viewText}</b></div>
		<div>BREAKFAST<b>선택 (1인 +<fmt:formatNumber value="${breakfastPrice}" pattern="#,###"/>원)</b></div>
	</div>

	<c:if test="${not empty room.description}">
		<p class="pre ti-desc"><c:out value="${room.description}"/></p>
	</c:if>

	<section class="ti-section">
		<h3>편의시설</h3>
		<c:if test="${empty amenityList}"><p class="muted">등록된 편의시설이 없습니다.</p></c:if>
		<div class="ti-amenities">
			<c:forEach var="a" items="${amenityList}"><span class="badge"><c:out value="${a.trim()}"/></span></c:forEach>   <%-- 쉼표로 나눠서 뱃지로 --%>
			<span class="badge">전 객실 금연</span>
		</div>
	</section>

	<section class="ti-section">
		<h3>투숙객 리뷰 <span class="muted">${type.reviewCount}개</span></h3>
		<c:if test="${empty reviewList}">
			<p class="muted">아직 작성된 리뷰가 없습니다.</p>
		</c:if>
		<c:forEach var="review" items="${reviewList}">
			<div class="review">
				<div class="head">
					<span class="stars"><c:forEach begin="1" end="${review.rating}">★</c:forEach><c:forEach begin="${review.rating + 1}" end="5">☆</c:forEach></span>
					&nbsp;<c:out value="${review.userId}"/> · <fmt:formatDate value="${review.regDate}" pattern="yyyy-MM-dd"/>
				</div>
				<div class="pre"><c:out value="${review.content}"/></div>
			</div>
		</c:forEach>
	</section>
</div>

<div class="ti-foot">
	<div class="price">
		<c:if test="${room.discountRate > 0}"><span class="rate">${room.discountRate}%</span></c:if>
		<span class="sale"><fmt:formatNumber value="${type.minPrice}" pattern="#,###"/>원~</span>
		<span class="unit">/ 1박</span>
		<div class="muted">고른 전망으로 예약합니다 (다음 화면에서 바꿀 수 있음)</div>
	</div>
	<%-- 그 날짜 다 찼으면 예약 대신 다른 날짜 --%>
	<c:if test="${hasDates and type.soldOut}">
		<a class="btn btn-line" id="tiReserve" href="#">다른 날짜 보기</a>
	</c:if>
	<c:if test="${not (hasDates and type.soldOut)}">
		<a class="btn btn-gold" id="tiReserve" href="#">예약하기</a>
	</c:if>
</div>
