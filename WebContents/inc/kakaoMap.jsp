<%@ page pageEncoding="UTF-8" %>
<%-- 카카오맵 (수업 키) + 길찾기 함수. 지도 쓰는 페이지에서 include --%>
<script src="https://dapi.kakao.com/v2/maps/sdk.js?appkey=6ee560a86c1b43a4626c134569c436be&libraries=services"></script>
<script>
	// 호텔 위치
	var HOTEL_NAME = "호텔 잠잠";
	var HOTEL_LAT = 37.3693;
	var HOTEL_LNG = 126.7236;

	// 키나 인터넷 문제로 지도가 안 불러와졌을 수도 있어서
	function kakaoReady() {
		return window.kakao && kakao.maps && kakao.maps.Map;
	}

	// 카카오맵 길찾기 주소 만들기 (내 위치 모르면 도착지만)
	function routeUrl(by, fromLat, fromLng) {
		var to = encodeURIComponent(HOTEL_NAME) + "," + HOTEL_LAT + "," + HOTEL_LNG;
		if (fromLat == null) {
			return "https://map.kakao.com/link/to/" + to;
		}
		return "https://map.kakao.com/link/by/" + by + "/" + encodeURIComponent("내 위치") + ","
				+ fromLat + "," + fromLng + "/" + to;
	}

	var myLat = null;
	var myLng = null;
	var posWaiting = false;

	// 페이지 열 때 미리 현재 위치 받아두기
	function findMyPos() {
		if (!navigator.geolocation) {
			return;
		}
		posWaiting = true;
		navigator.geolocation.getCurrentPosition(function (pos) {
			myLat = pos.coords.latitude;
			myLng = pos.coords.longitude;
			posWaiting = false;
		}, function () {
			posWaiting = false;
		}, { timeout: 8000, maximumAge: 600000 });
	}

	// 위치 아직 못 받았으면 창 먼저 열고 최대 3초 기다렸다가 주소 넣기 (팝업 차단 때문에)
	function openRoute(by) {
		if (!posWaiting) {
			window.open(routeUrl(by, myLat, myLng), "_blank");
			return;
		}
		var win = window.open("about:blank", "_blank");
		var count = 0;
		var timer = setInterval(function () {
			count++;
			if (!posWaiting || count >= 30) {
				clearInterval(timer);
				if (win) {
					win.location.href = routeUrl(by, myLat, myLng);
				}
			}
		}, 100);
	}
</script>
