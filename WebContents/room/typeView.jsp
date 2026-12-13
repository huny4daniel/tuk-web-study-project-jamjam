<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*,java.util.*,my.util.*,my.dao.*,my.model.*" %>
<%@ taglib prefix="c" uri="http://java.sun.com/jsp/jstl/core" %>
<%@ taglib prefix="fmt" uri="http://java.sun.com/jsp/jstl/fmt" %>
<%-- 방 먼저 흐름의 중간 단계 : 전망 고르기 팝업 내용 (roomPopup.js 가 불러옴) --%>
<%
	String roomType = request.getParameter("roomType");

	Connection conn = ConnectionProvider.getConnection();
	RoomType type = null;
	List<Room> roomsOfType = null;
	try {
		RoomDao roomDao = new RoomDao();
		if (roomType != null && !roomType.equals("")) {
			type = roomDao.selectType(conn, roomType, null, null, 1);
			roomsOfType = roomDao.selectByType(conn, roomType);
		}
	} finally {
		JdbcUtil.close(conn);
	}

	if (type == null) {
		out.println("<div class='empty'>객실 정보를 찾을 수 없습니다.</div>");
		return;
	}
	Room room = type.getRoom();

	// 전망별 [이름, 사진 방 번호, 1박 가격, 실 수, 설명] (메인 VIEW GUIDE 와 같은 설명)
	List<String[]> viewList = new ArrayList<String[]>();
	for (String v : type.getViews()) {
		int photoRoomId = room.getRoomId();
		int count = 0;
		for (Room r : roomsOfType) {
			if (v.equals(r.getViewType())) {
				if (count == 0) {
					photoRoomId = r.getRoomId();
				}
				count++;
			}
		}
		String desc = "배곧 신도시의 불빛이 반짝이는 야경 객실입니다. 합리적인 가격으로 머물기 좋습니다.";
		if (v.equals("파크뷰")) {
			desc = "배곧한울공원의 초록 산책로가 내려다보입니다. 아이와 함께라면 추천합니다.";
		} else if (v.equals("오션뷰")) {
			desc = "서해 바다가 창 가득 펼쳐집니다. 해 질 무렵 붉게 물드는 노을이 가장 아름답습니다.";
		}
		viewList.add(new String[] {
			v,
			String.valueOf(photoRoomId),
			String.valueOf(room.getSalePrice() + room.viewPriceOf(v)),   // 전망 추가 요금 포함
			String.valueOf(count),
			desc
		});
	}
%>
<c:set var="type" value="<%= type %>"/>
<c:set var="viewList" value="<%= viewList %>"/>
<c:set var="ctx" value="${pageContext.request.contextPath}"/>

<div class="tc-body">
	<span class="eyebrow">RESERVATION · STEP 1</span>
	<h2 class="ti-title" id="tiTitle"><c:out value="${type.roomType}"/> <span class="size">전망 선택</span></h2>
	<p class="muted" style="margin:0;">전망에 따라 요금과 창밖 풍경이 달라집니다. 전망을 고르면 그 전망의 예약 가능한 날짜를 보여 드립니다.</p>

	<div class="tv-list">
		<%-- 누르면 roomPopup.js 가 그 전망의 달력을 엶 --%>
		<c:forEach var="v" items="${viewList}">
			<button type="button" class="tv-card" data-view="${v[0]}">
				<img src="${ctx}/room/photo.jsp?roomId=${v[1]}" alt="<c:out value='${type.roomType}'/> ${v[0]}">
				<span class="tv-text">
					<span class="tv-name">${v[0]}</span>
					<span class="tv-price"><fmt:formatNumber value="${v[2]}" pattern="#,###"/>원~</span>
					<span class="tv-desc">${v[4]}</span>
					<span class="tv-count">${v[3]}실 운영</span>
				</span>
			</button>
		</c:forEach>
	</div>
</div>

<div class="ti-foot">
	<button type="button" class="btn btn-line btn-small" id="tvInfo">객실 정보 보기</button>
	<div class="tc-summary">전망을 고르면 날짜 선택으로 넘어갑니다</div>
</div>
