<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*,java.util.*,my.util.*,my.dao.*,my.model.*" %>
<%@ include file="/inc/header.jsp" %>

<%
	Connection conn = ConnectionProvider.getConnection();
	List<RoomType> typeList = null;
	try {
		typeList = new RoomDao().selectTypes(conn, null, null, 1);   // 날짜 없이 전체 유형
	} finally {
		JdbcUtil.close(conn);
	}
%>
<c:set var="typeList" value="<%= typeList %>"/>

<div class="container">
	<span class="eyebrow">ROOM TYPES</span>
	<h2 class="page-title">객실 유형</h2>
	<p class="page-sub">호텔 잠잠의 객실 ${typeList.size()}가지를 한눈에 비교해 보세요. 마음에 드는 객실의 [예약하기]를 누르면 날짜를 고를 수 있습니다.</p>

	<%-- 방 먼저 고르는 흐름 : [예약하기] 누르면 그 유형 달력 팝업 --%>
	<div class="type-list" data-type-popup="calendar">
		<c:forEach var="type" items="${typeList}">
			<c:set var="cardHref" value="${pageContext.request.contextPath}/room/roomDetail.jsp?roomType=${type.room.typeParam}"/>
			<article class="type-row">
				<a class="tr-photo tr-link" href="${cardHref}">
					<img src="<%= ctx %>/room/photo.jsp?roomId=${type.room.roomId}" alt="<c:out value='${type.roomType}'/>">
				</a>
				<div class="tr-body">
					<div class="tr-head">
						<a class="tr-link tr-name" href="${cardHref}"><c:out value="${type.roomType}"/></a>
						<span class="size">${type.room.roomSize}평 (${type.room.roomSizeM2}㎡) · ${type.totalCount}실</span>
						<c:if test="${type.reviewCount > 0}"><span class="tr-rating"><span class="stars">★</span> <fmt:formatNumber value="${type.avgRating}" pattern="0.0"/> <span class="muted">(${type.reviewCount})</span></span></c:if>
					</div>
					<p class="tr-desc"><c:out value="${type.room.description}"/></p>
					<p class="tr-for"><span>추천</span>${type.room.recommend}</p>
					<div class="tr-meta">기준 ${type.room.baseGuests}인 / 최대 ${type.room.capacity}인 · ${type.room.bedLabel} · ${type.viewText}</div>
				</div>
				<div class="tr-side">
					<div class="price">
						<c:if test="${type.room.discountRate > 0}"><span class="rate">${type.room.discountRate}%</span></c:if>
						<span class="sale"><fmt:formatNumber value="${type.minPrice}" pattern="#,###"/>원~</span>
						<span class="unit">/ 1박</span>
					</div>
					<a class="btn btn-gold btn-small" href="${cardHref}" data-type-calendar data-only-view="${type.onlyView}">예약하기</a>   <%-- 전망 하나뿐이면 전망 고르기 건너뜀 --%>
				</div>
			</article>
		</c:forEach>
	</div>
</div>

<%@ include file="/inc/typeModal.jsp" %>
<script src="<%= ctx %>/js/guestPicker.js?v=2"></script>
<%@ include file="/inc/footer.jsp" %>
