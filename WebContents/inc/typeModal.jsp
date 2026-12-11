<%@ page pageEncoding="UTF-8" %>
<%-- 객실 정보 / 달력 팝업 틀. 내용은 roomPopup.js 가 채움 --%>
<div class="modal" id="typeModal" data-ctx="${pageContext.request.contextPath}">
	<div class="dialog" role="dialog" aria-modal="true" aria-labelledby="tiTitle">
		<button type="button" class="close" onclick="closeTypeInfo()" title="닫기">×</button>
		<div id="typeModalBody"></div>
	</div>
</div>
<script src="${pageContext.request.contextPath}/js/roomPopup.js?v=6"></script>
