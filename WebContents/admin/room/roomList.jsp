<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*,java.util.*,my.util.*,my.dao.*,my.model.*" %>
<%@ include file="/inc/adminHeader.jsp" %>
<%
	final int ROOMS_PER_PAGE = 10;   // 한 페이지에 10실
	int pageNumber = 1;
	try {
		// page 값 이상하면 그냥 1페이지
		pageNumber = Integer.parseInt(request.getParameter("page"));
	} catch (Exception e) {
	}

	Connection conn = ConnectionProvider.getConnection();
	List<Room> roomList = null;
	int totalCount = 0;
	int pageTotal = 0;
	try {
		RoomDao dao = new RoomDao();
		totalCount = dao.selectCount(conn);
		// 전체 페이지 수 (수업 catalogPaging 이랑 같은 계산)
		pageTotal = totalCount / ROOMS_PER_PAGE;
		if (totalCount % ROOMS_PER_PAGE > 0) {
			pageTotal++;
		}
		// 범위 밖 페이지 막기
		if (pageNumber > pageTotal) pageNumber = pageTotal;
		if (pageNumber < 1) pageNumber = 1;
		roomList = dao.selectPage(conn, (pageNumber - 1) * ROOMS_PER_PAGE, ROOMS_PER_PAGE);   // limit 시작 위치, 개수
	} finally {
		JdbcUtil.close(conn);
	}
%>
<c:set var="roomList" value="<%= roomList %>"/>
<c:set var="totalCount" value="<%= totalCount %>"/>
<c:set var="pageTotal" value="<%= pageTotal %>"/>
<c:set var="pageNumber" value="<%= pageNumber %>"/>

<h2 class="page-title">객실 관리 <span class="muted" style="font-size:15px;">전체 ${totalCount}실</span></h2>
<p><a class="btn btn-gold" href="roomForm.jsp">+ 새 객실 등록</a></p>
<table class="list">
	<tr>
		<th>번호</th><th>사진</th><th>객실 유형</th><th>호실</th><th>정가</th><th>할인</th><th>판매가</th>
		<th>인원</th><th>침대</th><th>평점</th><th>예약</th><th>관리</th>
	</tr>
	<c:forEach var="room" items="${roomList}">
		<tr>
			<td>${room.roomId}</td>
			<td><img src="<%= ctx %>/room/photo.jsp?roomId=${room.roomId}" width="80" height="55" style="object-fit:cover; border-radius:3px;"></td>
			<td><b>${room.roomType}</b><br><span class="muted">${room.roomSize}평 · ${room.viewType}</span></td>
			<td>${room.roomNo}</td>
			<td><fmt:formatNumber value="${room.price}" pattern="#,###"/></td>
			<td>${room.discountRate}%</td>
			<td><fmt:formatNumber value="${room.salePrice}" pattern="#,###"/></td>
			<td>기준 ${room.baseGuests} / 최대 ${room.capacity}명<c:if test="${room.extraPrice > 0}"><br><span class="muted">1인 +<fmt:formatNumber value="${room.extraPrice}" pattern="#,###"/></span></c:if></td>
			<td>${room.bedCount}</td>
			<td><fmt:formatNumber value="${room.avgRating}" pattern="0.0"/></td>
			<td>${room.resCount}</td>
			<td style="white-space:nowrap;">
				<a class="btn btn-small" href="roomForm.jsp?roomId=${room.roomId}">수정</a>
				<a class="btn btn-small btn-red" href="roomDelete.jsp?roomId=${room.roomId}"
				   onclick="return confirm('${room.roomType} ${room.roomNo} 객실을 삭제하시겠습니까?')">삭제</a>
			</td>
		</tr>
	</c:forEach>
</table>

<%-- 페이지 번호 --%>
<div class="paging">
	<c:forEach var="i" begin="1" end="${pageTotal}">
		<a href="roomList.jsp?page=${i}" class="${i == pageNumber ? 'on' : ''}">${i}</a>
	</c:forEach>
</div>
<%@ include file="/inc/adminFooter.jsp" %>
