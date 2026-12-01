<%@ page pageEncoding="UTF-8" %>
<%--
	객실 유형 정보 팝업 틀 (roomList.jsp, index.jsp 에서 include)
	카드 목록에 data-type-popup="pay" 또는 "calendar" 를 붙이면 js/roomPopup.js 가 카드 클릭을 팝업으로 바꾼다.
	안쪽 내용은 room/typeInfo.jsp (객실 정보), room/typeCalendar.jsp (날짜 고르기) 를 불러와 채운다.
--%>
<div class="modal" id="typeModal" data-ctx="${pageContext.request.contextPath}">
	<div class="dialog" role="dialog" aria-modal="true" aria-labelledby="tiTitle">
		<button type="button" class="close" onclick="closeTypeInfo()" title="닫기">×</button>
		<div id="typeModalBody"></div>
	</div>
</div>
<script src="${pageContext.request.contextPath}/js/roomPopup.js?v=2"></script>
