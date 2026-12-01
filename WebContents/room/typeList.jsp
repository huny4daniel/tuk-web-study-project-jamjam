<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*,java.util.*,my.util.*,my.dao.*,my.model.*" %>
<%@ include file="/inc/header.jsp" %>
<%--
	객실 유형 소개 (상단 메뉴 [객실 유형])
	호텔의 모든 객실 유형을 한 줄씩 보여준다 : 사진, 설명, 추천 대상, 인원·침대·전망, 1박 요금 + [예약하기]
	날짜와 상관없는 소개 페이지라 남은 방은 세지 않는다 (RoomDao.selectTypes 에 날짜 null, 인원 1명 → 모든 객실)
	순서는 호실 번호 순 (낮은 층의 기본 객실 → 높은 층의 스위트)

	[예약하기] : 메인 인기 객실 팝업의 [예약하기] 와 같은 흐름 → 팝업 안 큰 달력에서 날짜·인원 고르기 → 결제 화면
	사진·이름을 누르면 메인 인기 객실 카드와 같은 객실 정보 팝업 (js/roomPopup.js, inc/typeModal.jsp)
--%>
<%
	Connection conn = ConnectionProvider.getConnection();
	List<RoomType> typeList = null;
	try {
		typeList = new RoomDao().selectTypes(conn, null, null, 1);
	} finally {
		JdbcUtil.close(conn);
	}
%>
<c:set var="typeList" value="<%= typeList %>"/>

<div class="container">
	<span class="eyebrow">ROOM TYPES</span>
	<h2 class="page-title">객실 유형</h2>
	<p class="page-sub">호텔 잠잠의 객실 ${typeList.size()}가지를 한눈에 비교해 보세요. 마음에 드는 객실의 [예약하기]를 누르면 날짜를 고를 수 있습니다.</p>

	<%-- data-type-popup="calendar" : 사진·이름을 누르면 객실 정보 팝업 (메인 인기 객실과 같음) --%>
	<div class="type-list" data-type-popup="calendar">
		<c:forEach var="type" items="${typeList}">
			<%-- 카드 주소는 객실 상세 (팝업은 여기서 roomType 만 떼어 씀, 새 탭으로 열 때는 객실 상세로) --%>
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
				<%-- 오른쪽 : 1박 요금, 아래쪽에 [예약하기] --%>
				<div class="tr-side">
					<div class="price">
						<c:if test="${type.room.discountRate > 0}"><span class="rate">${type.room.discountRate}%</span></c:if>
						<span class="sale"><fmt:formatNumber value="${type.minPrice}" pattern="#,###"/>원~</span>
						<span class="unit">/ 1박</span>
					</div>
					<a class="btn btn-gold btn-small" href="${cardHref}" data-type-calendar>예약하기</a>
				</div>
			</article>
		</c:forEach>
	</div>
</div>

<%@ include file="/inc/typeModal.jsp" %>
<%-- 팝업 달력 안의 인원 패널 --%>
<script src="<%= ctx %>/js/guestPicker.js?v=2"></script>
<%@ include file="/inc/footer.jsp" %>
