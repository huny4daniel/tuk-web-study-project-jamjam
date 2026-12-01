<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*,java.util.*,my.util.*,my.dao.*,my.model.*" %>
<%@ include file="/inc/header.jsp" %>
<%
	// 메인 화면 : 예약이 많은 인기 객실 유형 3개를 가져온다 (호실이 아니라 유형 단위)
	Connection conn = ConnectionProvider.getConnection();
	List<RoomType> popularList = null;
	try {
		RoomDao roomDao = new RoomDao();
		popularList = roomDao.selectPopularTypes(conn, 3);
	} finally {
		JdbcUtil.close(conn);
	}

	// 검색 띠의 날짜 기본값 : 오늘 체크인, 내일 체크아웃 ('yyyy-MM-dd' 문자열)
	String today = java.time.LocalDate.now().toString();
	String tomorrow = java.time.LocalDate.now().plusDays(1).toString();
%>
<c:set var="popularList" value="<%= popularList %>"/>

<!-- 가로로 긴 바다 사진 + 바로 아래 붙은 빠른 검색 -->
<section class="hero">
	<div class="photo">
		<div class="txt">
			<span class="eyebrow">시흥 배곧 · 바다 앞 호텔</span>
			<h1>오늘 밤은,<br>파도 소리에 잠잠.</h1>
			<p>바다 보며 쉬고, 노을 보며 자는 곳. 호텔 잠잠</p>
		</div>
	</div>

	<!-- 검색 버튼을 누르면 객실 목록 페이지로 날짜/인원이 전달된다 (GET 방식)
	     체크인·체크아웃 칸을 누르면 기간 선택 달력(js/rangePicker.js)이 열린다. 칸은 readonly(숫자 입력 불가), 실제 값은 hidden 칸 -->
	<form class="search-bar" action="<%= ctx %>/room/roomList.jsp" method="get" onsubmit="return checkDate(this)" data-range-picker data-lang="${sessionScope.LANG == 'en' ? 'en' : 'ko'}">
		<div class="field"><label for="checkInText">체크인</label><input type="text" id="checkInText" class="rp-in" readonly inputmode="none" autocomplete="off" placeholder="날짜 선택"><input type="hidden" name="checkIn" value="<%= today %>"></div>
		<div class="field"><label for="checkOutText">체크아웃</label><input type="text" id="checkOutText" class="rp-out" readonly inputmode="none" autocomplete="off" placeholder="날짜 선택"><input type="hidden" name="checkOut" value="<%= tomorrow %>"></div>
		<%-- 인원 : 칸을 누르면 [−] [+] 패널(js/guestPicker.js)이 열린다. 실제 값은 hidden 칸 --%>
		<div class="field guest-picker" data-guest-picker data-max="5"><label for="guestsText">인원</label><button type="button" id="guestsText" class="gp-toggle">성인 2명</button><input type="hidden" name="guests" value="2"><input type="hidden" name="children" value="0"></div>
		<input type="submit" class="btn btn-gold" value="객실 검색">
		<div class="range-picker" hidden></div>
	</form>
</section>

<div class="container" style="padding-top:0;">

	<section class="section intro">
		<div class="pic"></div>
		<div class="text">
			<span class="eyebrow">ABOUT</span>
			<h2>파도 소리와 함께<br>깊은 잠에 드는 곳</h2>
			<p>
				호텔 잠잠은 서해 바다를 마주한 작은 부티크 호텔입니다.
				모든 객실은 숙면을 위해 설계된 침구와 차음 설계를 갖추고 있으며,
				일부 객실에서는 창밖으로 서해의 노을을 감상할 수 있습니다.
			</p>
			<a class="btn btn-line" href="<%= ctx %>/room/roomList.jsp">예약하러 가기</a>
		</div>
	</section>

	<section class="section">
		<div class="section-head">
			<div><span class="eyebrow">BEST</span><h2>지금 가장 인기 있는 객실</h2></div>
			<a href="<%= ctx %>/room/typeList.jsp">전체 객실 보기 →</a>
		</div>
		<%-- 인기 객실 : 호실이 아니라 객실 유형 카드. 누르면 객실 정보 팝업 → [예약하기] → 팝업 안 달력에서 날짜 선택 → 결제 화면
		     (카드 주소는 객실 상세 : 새 탭으로 열 때만 씀) --%>
		<div class="cards" data-type-popup="calendar">
			<c:forEach var="type" items="${popularList}">
				<c:set var="cardHref" value="${pageContext.request.contextPath}/room/roomDetail.jsp?roomType=${type.room.typeParam}"/>
				<c:set var="cardNote" value="${type.totalCount}실 운영 · 리뷰 ${type.reviewCount}개"/>
				<%@ include file="/inc/typeCard.jsp" %>
			</c:forEach>
		</div>
	</section>

	<!-- 뷰 가이드 : 전망별 설명과 추천 시간대 -->
	<section class="section">
		<div class="section-head">
			<div><span class="eyebrow">VIEW GUIDE</span><h2>창밖 풍경으로 고르는 객실</h2></div>
		</div>
		<div class="views">
			<div class="view-item">
				<span class="tag">OCEAN</span>
				<h3>오션뷰</h3>
				<p>서해 바다가 창 가득 펼쳐집니다. 해 질 무렵 붉게 물드는 노을이 가장 아름답습니다.</p>
				<p class="best-time">추천 시간 · 17:00 ~ 18:30 노을</p>
			</div>
			<div class="view-item">
				<span class="tag">PARK</span>
				<h3>파크뷰</h3>
				<p>배곧한울공원의 초록 산책로가 내려다보입니다. 아이와 함께라면 추천합니다.</p>
				<p class="best-time">추천 시간 · 07:00 ~ 09:00 아침 산책</p>
			</div>
			<div class="view-item">
				<span class="tag">CITY</span>
				<h3>시티뷰</h3>
				<p>배곧 신도시의 불빛이 반짝이는 야경 객실입니다. 합리적인 가격으로 머물기 좋습니다.</p>
				<p class="best-time">추천 시간 · 20:00 이후 야경</p>
			</div>
		</div>
	</section>

	<section class="section">
		<div class="section-head no-line">
			<div><span class="eyebrow">WHY JAMJAM</span><h2>잠잠에서만 누리는 것</h2></div>
		</div>
		<div class="features">
			<div class="item">
				<svg viewBox="0 0 28 28" fill="none" stroke="currentColor" stroke-width="1.2"><path d="M2 17c3 0 3-2.5 6-2.5s3 2.5 6 2.5 3-2.5 6-2.5 3 2.5 6 2.5M2 22c3 0 3-2.5 6-2.5s3 2.5 6 2.5 3-2.5 6-2.5 3 2.5 6 2.5"/><path d="M8 11a6 6 0 0 1 12 0"/></svg>
				<h3>오션뷰 객실</h3>
				<p>서해 바다와 노을이 보이는 객실을 운영합니다. 결제 화면의 객실 옵션에서 전망을 '오션뷰'로 골라 보세요.</p>
			</div>
			<div class="item">
				<svg viewBox="0 0 28 28" fill="none" stroke="currentColor" stroke-width="1.2"><rect x="5" y="12.5" width="18" height="3"/><path d="M19.5 12.5v3"/><circle cx="14" cy="14" r="11"/><path d="M6.2 21.8L21.8 6.2"/></svg>
				<h3>전 객실 금연</h3>
				<p>모든 객실이 비흡연 객실이라 담배 냄새 없이 깨끗합니다. 흡연은 1층 야외 지정 구역에서만 가능합니다.</p>
			</div>
			<div class="item">
				<svg viewBox="0 0 28 28" fill="none" stroke="currentColor" stroke-width="1.2"><rect x="3" y="8" width="22" height="13"/><path d="M3 13h22M9 8v13"/></svg>
				<h3>회원 전용 혜택</h3>
				<p>회원가입하면 10% 할인 쿠폰이 쿠폰함에 바로 들어옵니다. 쿠폰 번호 입력 없이 결제 화면에서 골라 쓰세요.</p>
			</div>
		</div>
		<p class="links">
			<a class="btn btn-line" href="<%= ctx %>/info/location.jsp">오시는 길</a>
			<a class="btn btn-line" href="<%= ctx %>/info/tour.jsp">주변 즐길거리</a>
		</p>
	</section>
</div>

<%@ include file="/inc/typeModal.jsp" %>

<script src="<%= ctx %>/js/rangePicker.js?v=4"></script>
<script src="<%= ctx %>/js/guestPicker.js?v=2"></script>
<script>
	// 체크인/체크아웃 둘 중 하나만 넣었거나 순서가 거꾸로면 막기
	function checkDate(f) {
		if ((f.checkIn.value == "") != (f.checkOut.value == "")) {
			alert("체크인과 체크아웃 날짜를 모두 선택하세요.");
			return false;
		}
		if (f.checkIn.value != "" && f.checkIn.value >= f.checkOut.value) {
			alert("체크아웃은 체크인 다음 날 이후여야 합니다.");
			return false;
		}
		return true;
	}
</script>
<%@ include file="/inc/footer.jsp" %>
