<%@ page pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="http://java.sun.com/jsp/jstl/core" %>
<%@ taglib prefix="fmt" uri="http://java.sun.com/jsp/jstl/fmt" %>
<%-- 객실 유형 카드 한 장 (메인, 목록에서 include). type, cardHref 를 넘겨받음 --%>
<div class="card ${type.soldOut ? 'sold' : ''}">
	<a href="${cardHref}">
		<div class="photo">
			<img src="${pageContext.request.contextPath}/room/photo.jsp?roomId=${type.room.roomId}" alt="<c:out value='${type.roomType}'/>">
			<%-- 예약 2번 이상이면 인기 표시 --%>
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
				<%-- 리뷰 없으면 NEW --%>
				<c:if test="${type.reviewCount == 0}"><span class="new">NEW</span></c:if>
				<c:if test="${type.reviewCount > 0}"><span class="stars">★</span> <fmt:formatNumber value="${type.avgRating}" pattern="0.0"/> <span class="muted">(${type.reviewCount})</span></c:if>
			</div>
			<div class="tags">${type.viewText}</div>
			<div class="price">
				<c:if test="${type.room.discountRate > 0}"><span class="rate">${type.room.discountRate}%</span></c:if>
				<span class="sale"><fmt:formatNumber value="${type.minPrice}" pattern="#,###"/>원~</span>
				<span class="unit">/ 1박</span>
			</div>
		</div>
	</a>
</div>
