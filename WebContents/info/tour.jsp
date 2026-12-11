<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ include file="/inc/header.jsp" %>
<%@ include file="/inc/kakaoMap.jsp" %>
<div class="container">
	<span class="eyebrow">AROUND</span>
	<h2 class="page-title">주변 즐길거리</h2>
	<p class="page-sub">카드를 누르면 지도에서 위치를 보여드립니다. 지도의 마커를 눌러도 이름이 나옵니다.</p>

	<div class="tabs" id="tourTabs">
		<a class="on" href="javascript:showGroup('all')" data-group="all">전체</a>   <%-- 탭 누르면 그 분류만 --%>
		<a href="javascript:showGroup('sight')" data-group="sight">관광지</a>
		<a href="javascript:showGroup('activity')" data-group="activity">체험</a>
		<a href="javascript:showGroup('food')" data-group="food">맛집</a>
	</div>

	<div id="map" class="map tour-map"><p class="muted" style="padding:20px;">지도를 불러오는 중입니다...</p></div>

	<h3 class="tour-head" data-group="sight">관광지</h3>
	<div class="info-grid tour-list" data-group="sight">
		<%-- 좌표는 data- 속성에 넣어 두고 스크립트에서 마커로 찍음 --%>
		<a class="item place" href="#map" data-lat="37.3456" data-lng="126.6874"><div class="tag">차로 10분</div><h3>오이도 빨강등대</h3>서해 바다와 노을을 한눈에 볼 수 있는 오이도의 대표 명소입니다.</a>
		<a class="item place" href="#map" data-lat="37.3736" data-lng="126.7177"><div class="tag">도보 5분</div><h3>배곧한울공원</h3>바다를 따라 이어진 산책로와 해수체험장이 있는 공원입니다.</a>
		<a class="item place" href="#map" data-lat="37.3893" data-lng="126.7795"><div class="tag">차로 20분</div><h3>시흥갯골생태공원</h3>내만 갯골과 염전의 흔적을 볼 수 있는 생태공원입니다.</a>
	</div>

	<h3 class="tour-head" data-group="activity">체험</h3>
	<div class="info-grid tour-list" data-group="activity">
		<a class="item place" href="#map" data-lat="37.3752" data-lng="126.7158"><div class="tag">여름 시즌</div><h3>해수 체험장</h3>배곧한울공원의 해수풀에서 아이와 함께 물놀이를 즐길 수 있습니다.</a>
		<a class="item place" href="#map" data-lat="37.3420" data-lng="126.6850"><div class="tag">사전 예약</div><h3>갯벌 체험</h3>물때에 맞춰 조개 캐기 등 갯벌 체험 프로그램에 참여할 수 있습니다.</a>
		<a class="item place" href="#map" data-lat="37.3697" data-lng="126.7228"><div class="tag">상시</div><h3>자전거 대여</h3>호텔 프런트에서 자전거를 빌려 해안 산책로를 달려 보세요.</a>
	</div>

	<h3 class="tour-head" data-group="food">맛집</h3>
	<div class="info-grid tour-list" data-group="food">
		<a class="item place" href="#map" data-lat="37.3440" data-lng="126.6890"><div class="tag">해산물</div><h3>오이도 조개구이 거리</h3>바다를 보며 조개구이와 칼국수를 즐길 수 있습니다.</a>
		<a class="item place" href="#map" data-lat="37.3905" data-lng="126.7410"><div class="tag">회</div><h3>월곶포구</h3>포구에서 바로 들어온 신선한 회를 맛볼 수 있습니다.</a>
		<a class="item place" href="#map" data-lat="37.3655" data-lng="126.7185"><div class="tag">카페</div><h3>배곧 해안 카페거리</h3>노을이 예쁜 오션뷰 카페들이 모여 있습니다.</a>
	</div>
</div>

<script>
	var places = document.querySelectorAll(".place");
	var map = null;
	var popup = null;
	var markers = [];

	if (kakaoReady()) {
		// 지도 그리기
		var hotelPos = new kakao.maps.LatLng(HOTEL_LAT, HOTEL_LNG);
		map = new kakao.maps.Map(document.getElementById("map"), { center: hotelPos, level: 7 });
		popup = new kakao.maps.InfoWindow({ removable: true });

		// 호텔은 별 마커로 구분
		var starImage = new kakao.maps.MarkerImage(
				"https://t1.daumcdn.net/localimg/localimages/07/mapapidoc/markerStar.png", new kakao.maps.Size(24, 35));
		var hotelMarker = new kakao.maps.Marker({ map: map, position: hotelPos, title: HOTEL_NAME, image: starImage });
		kakao.maps.event.addListener(hotelMarker, "click", function () { openPopup(hotelMarker, HOTEL_NAME, "숙소"); });

		// 장소마다 마커 찍고 전부 보이게 범위 맞추기
		var bounds = new kakao.maps.LatLngBounds();
		bounds.extend(hotelPos);
		for (var i = 0; i < places.length; i++) {
			var card = places[i];
			var pos = new kakao.maps.LatLng(Number(card.dataset.lat), Number(card.dataset.lng));
			var marker = new kakao.maps.Marker({ map: map, position: pos, title: card.querySelector("h3").textContent });
			markers.push(marker);
			bounds.extend(pos);
			addMarkerClick(marker, card);
		}
		map.setBounds(bounds);
	} else {   // 지도 못 불러왔을 때
		document.getElementById("map").innerHTML =
			'<p class="muted" style="padding:20px;">카카오 지도를 불러오지 못했습니다. 인터넷 연결이나 지도 키 설정을 확인하세요.</p>';
	}

	// 반복문 안에서 바로 쓰면 마지막 카드만 잡혀서 함수로 뺌
	function addMarkerClick(marker, card) {
		kakao.maps.event.addListener(marker, "click", function () {
			openPopup(marker, card.querySelector("h3").textContent, card.querySelector(".tag").textContent);
		});
	}

	// 마커 위 말풍선 (하나만 열리게)
	function openPopup(marker, name, tag) {
		popup.close();
		popup.setContent('<div class="map-label"><b>' + name + '</b> · ' + tag + '</div>');
		popup.open(map, marker);
	}

	// 카드 누르면 그 장소로 지도 이동
	for (var i = 0; i < places.length; i++) {
		places[i].addEventListener("click", function () {
			if (map == null) return;
			var idx = Array.prototype.indexOf.call(places, this);
			map.setLevel(4);
			map.panTo(markers[idx].getPosition());
			openPopup(markers[idx], this.querySelector("h3").textContent, this.querySelector(".tag").textContent);
		});
	}

	// 탭 바꾸면 카드랑 마커 같이 숨김
	function showGroup(group) {
		var tabs = document.querySelectorAll("#tourTabs a");
		for (var i = 0; i < tabs.length; i++) {
			tabs[i].className = (tabs[i].dataset.group == group) ? "on" : "";
		}
		var blocks = document.querySelectorAll(".tour-head, .tour-list");
		for (var i = 0; i < blocks.length; i++) {
			blocks[i].style.display = (group == "all" || blocks[i].dataset.group == group) ? "" : "none";
		}
		if (map == null) return;
		popup.close();
		for (var i = 0; i < places.length; i++) {
			var g = places[i].parentNode.dataset.group;
			markers[i].setMap(group == "all" || g == group ? map : null);
		}
	}
</script>
<%@ include file="/inc/footer.jsp" %>
