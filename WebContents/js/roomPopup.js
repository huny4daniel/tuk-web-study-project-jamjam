/* =========================================================
   객실 유형 정보 팝업 (inc/typeModal.jsp 와 같이 씀)
   카드 목록을 감싼 칸에 data-type-popup 을 붙이면, 그 안의 카드를 눌렀을 때 바로 이동하지 않고 팝업을 띄운다.
     data-type-popup="pay"      : 객실 예약 목록(roomList.jsp) - 팝업의 [예약하기] → 카드 주소(결제 화면)로 이동
     data-type-popup="calendar" : 메인 인기 객실(index.jsp)    - 팝업의 [예약하기] → 팝업 안에 큰 달력 → 날짜 고르고 결제 화면으로
                                  객실 유형 소개(typeList.jsp) 도 같음 (카드 대신 .tr-link 사진·이름)
   data-type-calendar 를 붙인 링크(typeList.jsp 의 [예약하기]) : 객실 정보 팝업을 건너뛰고 바로 큰 달력 팝업
   팝업 내용 : room/typeInfo.jsp (객실 정보), room/typeCalendar.jsp (달력) 을 fetch 로 불러와 넣는다.
   ========================================================= */
(function () {
	var modal = document.getElementById("typeModal");
	if (!modal) return;
	var ctx = modal.dataset.ctx;                     // 예) /hotel
	var body = document.getElementById("typeModalBody");
	var dialog = modal.querySelector(".dialog");

	// 카드 클릭 → 팝업 열기 (Ctrl/Shift 클릭 = 새 탭으로 열기는 그대로 둠)
	var lists = document.querySelectorAll("[data-type-popup]");
	for (var i = 0; i < lists.length; i++) {
		lists[i].addEventListener("click", function (e) {
			var a = e.target.closest(".card a, a.tr-link");
			if (!a || e.ctrlKey || e.metaKey || e.shiftKey) return;
			e.preventDefault();
			openTypeInfo(a.href, this.dataset.typePopup);
		});
	}

	// [예약하기] 바로가기 (객실 유형 소개 typeList.jsp) : 메인 인기 객실 팝업의 [예약하기] 와 같은 달력 팝업을 바로 연다
	//   달력의 [‹ 객실 정보] 를 누르면 객실 정보 팝업으로 (메인과 같은 흐름)
	var calLinks = document.querySelectorAll("[data-type-calendar]");
	for (var k = 0; k < calLinks.length; k++) {
		calLinks[k].addEventListener("click", function (e) {
			if (e.ctrlKey || e.metaKey || e.shiftKey) return;
			e.preventDefault();
			modal.classList.add("on");
			document.body.classList.add("modal-open");
			openCalendar(this.href, "");
		});
	}

	// 주소의 ?roomType=..&checkIn=.. 부분만 떼어 냄
	function queryOf(href) {
		var q = href.indexOf("?");
		return q < 0 ? "" : href.substring(q);
	}

	// 영어 화면인가? (영어면 inc/translate.jsp 가 html lang="en" 으로 바꾸고 jamjamTranslate 를 만들어 둔다)
	function isEnPage() {
		return document.documentElement.lang == "en";
	}
	// 팝업에 넣은 한글을 영어로 (영어 화면일 때만, 페이지 번역과 같은 캐시·규칙 사용)
	function translatePopup() {
		if (window.jamjamTranslate) jamjamTranslate(body);
	}

	// 조각 페이지를 불러와 팝업에 넣는다
	function load(url, done) {
		body.innerHTML = '<div class="loading">' + (isEnPage() ? "Loading…" : "불러오는 중…") + '</div>';
		dialog.scrollTop = 0;
		fetch(url)
			.then(function (res) { return res.text(); })
			.then(function (html) {
				body.innerHTML = html;
				dialog.scrollTop = 0;
				if (done) done();
				translatePopup();   // done() 이 그린 달력·인원 칸까지 넣은 뒤 번역
			})
			.catch(function () {
				body.innerHTML = '<div class="loading">' + (isEnPage() ? "Could not load the information. Please try again later."
						: "정보를 불러오지 못했습니다. 잠시 후 다시 시도해 주세요.") + '</div>';
			});
	}

	// ① 객실 정보 팝업
	function openTypeInfo(cardHref, mode) {
		modal.classList.add("on");
		document.body.classList.add("modal-open");
		load(ctx + "/room/typeInfo.jsp" + queryOf(cardHref), function () {
			var btn = document.getElementById("tiReserve");
			if (!btn) return;
			btn.href = cardHref;   // 새 탭으로 열 때를 위한 주소
			btn.addEventListener("click", function (e) {
				e.preventDefault();
				// 팝업에서 보고 있던 전망 → 결제 화면에서 기본으로 선택 (prefView)
				var on = body.querySelector(".ti-view.on");
				var pref = on ? "&prefView=" + encodeURIComponent(on.dataset.view) : "";
				if (mode == "calendar") {
					openCalendar(cardHref, pref);   // 메인 : 팝업 안 달력에서 날짜 고르기
				} else {
					location.href = cardHref + pref; // 목록 : 결제 화면(마감이면 객실 상세)으로
				}
			});
		});
	}

	// ② 날짜 고르기 (큰 달력)
	function openCalendar(cardHref, pref) {
		load(ctx + "/room/typeCalendar.jsp" + queryOf(cardHref) + pref, function () {
			startCalendar(function () { openTypeInfo(cardHref, "calendar"); });
		});
	}

	window.closeTypeInfo = function () {
		modal.classList.remove("on");
		document.body.classList.remove("modal-open");
		body.innerHTML = "";
	};
	modal.addEventListener("click", function (e) {
		if (e.target == modal) closeTypeInfo();
	});
	document.addEventListener("keydown", function (e) {
		if (e.key == "Escape" && modal.classList.contains("on")) closeTypeInfo();
	});

	// 팝업 안 전망 버튼 : 큰 사진을 그 전망 사진으로 바꾼다
	window.showView = function (btn) {
		document.getElementById("tiPhoto").src = btn.dataset.src;
		var all = body.querySelectorAll(".ti-view");
		for (var i = 0; i < all.length; i++) all[i].classList.remove("on");
		btn.classList.add("on");
	};

	/* ---------- 달력 (객실 상세 roomDetail.jsp 의 달력과 같은 규칙) ----------
	   그 날 밤 이 유형에서 인원이 맞는 방이 모두 찼으면 '마감'.
	   체크인 ~ 체크아웃 동안 계속 비어 있는 방이 하나라도 있어야 고를 수 있다 (중간에 방을 옮기지 않도록). */
	function startCalendar(goBack) {
		var data = JSON.parse(document.getElementById("tcData").textContent);
		var rooms = data.rooms;      // [ {id: 3, cap: 3}, ... ]
		var booked = data.booked;    // [ {roomId: 3, checkIn: "2026-12-24", checkOut: "2026-12-26"}, ... ]
		var f = document.getElementById("tcForm");
		var isEn = data.en;
		var WEEK = isEn ? ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"] : ["일", "월", "화", "수", "목", "금", "토"];
		var MONTHS = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"];

		function dateStr(y, m, d) {
			return y + "-" + (m < 10 ? "0" + m : m) + "-" + (d < 10 ? "0" + d : d);
		}
		function nextDay(day) {
			var d = new Date(Number(day.substring(0, 4)), Number(day.substring(5, 7)) - 1, Number(day.substring(8, 10)) + 1);
			return dateStr(d.getFullYear(), d.getMonth() + 1, d.getDate());
		}
		function roomBusy(roomId, checkIn, checkOut) {
			for (var i = 0; i < booked.length; i++) {
				if (booked[i].roomId == roomId && booked[i].checkIn < checkOut && booked[i].checkOut > checkIn) return true;
			}
			return false;
		}
		function hasFreeRoom(checkIn, checkOut) {
			var guests = Number(f.guests.value);
			for (var i = 0; i < rooms.length; i++) {
				if (rooms[i].cap >= guests && !roomBusy(rooms[i].id, checkIn, checkOut)) return true;
			}
			return false;
		}
		function isBooked(day) {
			return !hasFreeRoom(day, nextDay(day));
		}

		var now = new Date();
		var todayStr = dateStr(now.getFullYear(), now.getMonth() + 1, now.getDate());
		var calYear = now.getFullYear();
		var calMonth = now.getMonth() + 1;

		function monthHtml(y, m) {
			var title = isEn ? MONTHS[m - 1] + " " + y : y + "년 " + m + "월";
			var html = '<div class="cal-month"><div class="cal-title">' + title + '</div><div class="cal-grid">';
			for (var w = 0; w < 7; w++) html += '<span class="wk">' + WEEK[w] + '</span>';
			var firstDay = new Date(y, m - 1, 1).getDay();
			var lastDate = new Date(y, m, 0).getDate();
			for (var i = 0; i < firstDay; i++) html += '<span></span>';
			for (var d = 1; d <= lastDate; d++) {
				var day = dateStr(y, m, d);
				var cls = "day";
				if (day < todayStr) cls += " past";
				else if (isBooked(day)) cls += " booked";
				if (day == f.checkIn.value || day == f.checkOut.value) cls += " pick";
				else if (f.checkIn.value != "" && f.checkOut.value != "" && day > f.checkIn.value && day < f.checkOut.value) cls += " sel";
				html += '<button type="button" class="' + cls + '" data-day="' + day + '"' + (day < todayStr ? ' disabled' : '') + '>' + d + '</button>';
			}
			return html + '</div></div>';
		}

		function draw() {
			var y2 = calMonth == 12 ? calYear + 1 : calYear;
			var m2 = calMonth == 12 ? 1 : calMonth + 1;
			document.getElementById("tcCalendar").innerHTML = monthHtml(calYear, calMonth) + monthHtml(y2, m2);
			showSummary();
		}

		// 아래 줄 : 고른 기간 · 몇 박 · 예상 금액
		function showSummary() {
			var box = document.getElementById("tcSummary");
			var btn = document.getElementById("tcSubmit");
			// 이 줄은 날짜를 누를 때마다 다시 쓰므로 번역 스크립트 대신 여기서 영어 문구를 고른다 (isEn)
			if (Number(f.guests.value) > data.maxGuests) {
				box.innerHTML = isEn ? "This room fits up to " + data.maxGuests + " guests. Please reduce the number of guests or choose another room."
						: "이 객실은 최대 " + data.maxGuests + "명까지 묵을 수 있습니다. 인원을 줄이거나 다른 객실을 골라 주세요.";
				btn.disabled = true;
				return;
			}
			if (f.checkIn.value == "") {
				box.innerHTML = isEn ? "Select a check-in date" : "체크인 날짜를 고르세요";
				btn.disabled = true;
				return;
			}
			if (f.checkOut.value == "") {
				box.innerHTML = "<b>" + f.checkIn.value + "</b>" + (isEn ? " check-in · select a check-out date" : " 체크인 · 체크아웃 날짜를 고르세요");
				btn.disabled = true;
				return;
			}
			var nights = Math.round((new Date(f.checkOut.value) - new Date(f.checkIn.value)) / 86400000);
			var adults = Number(f.guests.value) - Number(f.children.value);   // 어린이는 인원 추가 요금 없음 → 성인 수로
			var extra = adults > data.baseGuests ? (adults - data.baseGuests) * data.extraPrice : 0;
			var total = nights * (data.minPrice + extra);
			box.innerHTML = "<b>" + f.checkIn.value + " ~ " + f.checkOut.value + "</b> · " + nights + (isEn ? " night(s)" : "박")
					+ "<br><span class='muted'>" + (isEn ? "Estimated from KRW " + total.toLocaleString() + " (varies with view and breakfast)"
					: "예상 금액 " + total.toLocaleString() + "원부터 (전망·조식에 따라 달라짐)") + "</span>";
			btn.disabled = false;
		}

		document.getElementById("tcCalendar").addEventListener("click", function (e) {
			var b = e.target.closest("button.day");
			if (!b || b.disabled) return;
			var day = b.dataset.day;
			var choosingOut = f.checkIn.value != "" && f.checkOut.value == "" && day > f.checkIn.value;
			if (choosingOut) {
				if (!hasFreeRoom(f.checkIn.value, day)) {
					alert(isEn ? "No room stays free for the whole period. Please choose other dates." : "선택한 기간 동안 계속 비어 있는 방이 없습니다. 다른 날짜를 골라 주세요.");
					return;
				}
				f.checkOut.value = day;
			} else {
				if (isBooked(day)) {
					alert(isEn ? "This room type is fully booked on that date." : "이 객실 유형은 그 날 모두 예약되었습니다.");
					return;
				}
				f.checkIn.value = day;
				f.checkOut.value = "";
			}
			draw();
		});

		document.getElementById("tcPrev").onclick = function () {
			calMonth--;
			if (calMonth < 1) { calMonth = 12; calYear--; }
			draw();
		};
		document.getElementById("tcNext").onclick = function () {
			calMonth++;
			if (calMonth > 12) { calMonth = 1; calYear++; }
			draw();
		};
		document.getElementById("tcBack").onclick = goBack;

		// 인원 패널 연결 (fetch 로 넣은 HTML 이라 페이지가 열릴 때 연결되지 않았음, js/guestPicker.js)
		if (window.setupGuestPickers) setupGuestPickers(f);

		// 인원을 바꾸면 그 인원이 묵을 수 있는 방 기준으로 다시 계산 (고른 기간에 방이 없으면 날짜를 다시 고르게)
		f.guests.onchange = function () {
			if (f.checkIn.value != "" && f.checkOut.value != "" && !hasFreeRoom(f.checkIn.value, f.checkOut.value)) {
				alert(isEn ? "No rooms are left for this many guests in the selected period. Please choose the dates again." : "이 인원으로는 선택한 기간에 남은 방이 없습니다. 날짜를 다시 골라 주세요.");
				f.checkIn.value = "";
				f.checkOut.value = "";
			}
			draw();
		};

		f.onsubmit = function () {
			if (f.checkIn.value == "" || f.checkOut.value == "") {
				alert(isEn ? "Select check-in and check-out dates on the calendar." : "체크인과 체크아웃 날짜를 달력에서 선택하세요.");
				return false;
			}
			if (!hasFreeRoom(f.checkIn.value, f.checkOut.value)) {
				alert(isEn ? "No rooms are left for the selected period." : "선택한 기간에 남은 방이 없습니다.");
				return false;
			}
			return true;
		};

		draw();
	}
})();
