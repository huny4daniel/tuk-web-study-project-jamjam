<%@ page pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="http://java.sun.com/jsp/jstl/core" %>
<%@ taglib prefix="fmt" uri="http://java.sun.com/jsp/jstl/fmt" %>
<%--
	객실 유형 카드 한 장 (메인 index.jsp 의 인기 객실과 객실 예약 목록 roomList.jsp 에서 같이 씀)
	<c:forEach var="type" ...> 안에서 include 하고, include 하기 전에 아래 두 값을 c:set 으로 정해 둔다.
	  cardHref : 카드를 눌렀을 때 갈 주소 (목록 : 결제 화면, 메인 : 객실 상세)
	  cardNote : 사진 아래 작은 글자 (목록 : "남은 객실 3실", 비워 두면 "ROOM TYPE")
	검색 기간에 남은 방이 없는 유형(type.soldOut)은 사진 위에 SOLD OUT 을 표시
	(조각 파일이라 ctx 변수 대신 ${pageContext.request.contextPath} 로 /hotel 같은 주소 앞부분을 씀)
--%>
<div class="card ${type.soldOut ? 'sold' : ''}">
	<a href="${cardHref}">
		<div class="photo">
			<img src="${pageContext.request.contextPath}/room/photo.jsp?roomId=${type.room.roomId}" alt="<c:out value='${type.roomType}'/>">
			<c:if test="${type.resCount >= 2 and not type.soldOut}"><span class="hot">인기</span></c:if>
			<c:if test="${type.soldOut}">
				<div class="sold-out"><b>SOLD OUT</b><span>선택한 기간에 남은 객실이 없습니다</span></div>
			</c:if>
		</div>
		<div class="body">
			<div class="type">${empty cardNote ? 'ROOM TYPE' : cardNote}</div>
			<div class="name"><c:out value="${type.roomType}"/> <span class="size">${type.room.roomSize}평 (${type.room.roomSizeM2}㎡)</span></div>
			<div class="info">
				기준 ${type.room.baseGuests}인 (최대 ${type.room.capacity}인) · ${type.room.bedLabel} ·
				<c:if test="${type.reviewCount == 0}"><span class="new">NEW</span></c:if>
				<c:if test="${type.reviewCount > 0}"><span class="stars">★</span> <fmt:formatNumber value="${type.avgRating}" pattern="0.0"/> <span class="muted">(${type.reviewCount})</span></c:if>
			</div>
			<%-- 이 유형에서 고를 수 있는 전망 (전망·조식은 결제 화면에서 고름) --%>
			<div class="tags">${type.viewText}</div>
			<div class="price">
				<c:if test="${type.room.discountRate > 0}"><span class="rate">${type.room.discountRate}%</span></c:if>
				<span class="sale"><fmt:formatNumber value="${type.minPrice}" pattern="#,###"/>원~</span>
				<span class="unit">/ 1박</span>
			</div>
		</div>
	</a>
</div>
