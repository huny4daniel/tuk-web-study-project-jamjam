/* =========================================================
   기간 선택 달력 위젯 (메인 index.jsp 검색 띠)
   체크인·체크아웃 칸을 누르면 아래에 두 달짜리 달력이 열리고,
   첫 번째로 누른 날 = 체크인, 두 번째로 누른 날 = 체크아웃 → 기간이 한 번에 들어가고 달력이 닫힌다.
   칸은 readonly 라 키보드로 숫자를 칠 수 없다. 실제로 서버에 보내는 값은 hidden 칸(yyyy-MM-dd).

   사용법 (HTML)
     <form ... data-range-picker data-lang="ko">
       <input type="text" class="rp-in" readonly>  <input type="hidden" name="checkIn">
       <input type="text" class="rp-out" readonly> <input type="hidden" name="checkOut">
       <div class="range-picker" hidden></div>
   ========================================================= */
(function () {
	var forms = document.querySelectorAll("[data-range-picker]");
	for (var i = 0; i < forms.length; i++) setup(forms[i]);

	function setup(form) {
		var en = form.dataset.lang == "en";
		var WEEK = en ? ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"] : ["일", "월", "화", "수", "목", "금", "토"];
		var MONTHS = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
		var inText = form.querySelector(".rp-in"), outText = form.querySelector(".rp-out");
		var inVal = form.checkIn, outVal = form.checkOut;
		var box = form.querySelector(".range-picker");

		var picking = "in";      // 다음에 누르는 날이 체크인인지(in) 체크아웃인지(out)
		var hoverDay = "";       // 체크아웃을 고르는 중 마우스를 올린 날 (기간 미리보기)
		var now = new Date();
		var todayStr = dateStr(now.getFullYear(), now.getMonth() + 1, now.getDate());
		var calYear, calMonth;   // 왼쪽 달

		function dateStr(y, m, d) {
			return y + "-" + (m < 10 ? "0" + m : m) + "-" + (d < 10 ? "0" + d : d);
		}
		function parse(day) {
			return new Date(Number(day.substring(0, 4)), Number(day.substring(5, 7)) - 1, Number(day.substring(8, 10)));
		}
		function addDays(day, n) {
			var d = parse(day);
			d.setDate(d.getDate() + n);
			return dateStr(d.getFullYear(), d.getMonth() + 1, d.getDate());
		}
		function nightsOf(a, b) {
			return Math.round((parse(b) - parse(a)) / 86400000);
		}
		// 'yyyy-MM-dd' → "12월 24일 (목)" / "Dec 24 (Thu)"  (withYear 면 앞에 연도까지 : "2026년 12월 24일 (목)")
		function label(day, withYear) {
			if (!day) return "";
			var d = parse(day);
			return en ? MONTHS[d.getMonth()] + " " + d.getDate() + (withYear ? ", " + d.getFullYear() : "") + " (" + WEEK[d.getDay()] + ")"
					: (withYear ? d.getFullYear() + "년 " : "") + (d.getMonth() + 1) + "월 " + d.getDate() + "일 (" + WEEK[d.getDay()] + ")";
		}

		function showText() {
			inText.value = label(inVal.value, true);   // 검색 칸에는 연도까지
			outText.value = label(outVal.value, true);
		}

		function monthHtml(y, m) {
			var title = en ? MONTHS[m - 1] + " " + y : y + "년 " + m + "월";
			var html = '<div class="rp-month"><div class="rp-title">' + title + '</div><div class="rp-grid">';
			for (var w = 0; w < 7; w++) html += '<span class="wk' + (w == 0 ? ' sun' : '') + '">' + WEEK[w] + '</span>';
			var firstDay = new Date(y, m - 1, 1).getDay();
			var lastDate = new Date(y, m, 0).getDate();
			for (var i = 0; i < firstDay; i++) html += '<span></span>';
			// 기간 끝 : 체크아웃이 있으면 체크아웃, 고르는 중이면 마우스 올린 날
			var start = inVal.value;
			var end = picking == "out" ? (hoverDay > start ? hoverDay : "") : outVal.value;
			for (var d = 1; d <= lastDate; d++) {
				var day = dateStr(y, m, d);
				var cls = "rp-day";
				if (day < todayStr) cls += " past";
				if (day == todayStr) cls += " today";
				if (day == start) cls += " start";
				if (end && day == end) cls += " end";
				if (start && end && day > start && day < end) cls += " in-range";
				html += '<button type="button" class="' + cls + '" data-day="' + day + '"' + (day < todayStr ? ' disabled' : '') + '>' + d + '</button>';
			}
			return html + '</div></div>';
		}

		function draw() {
			var y2 = calMonth == 12 ? calYear + 1 : calYear;
			var m2 = calMonth == 12 ? 1 : calMonth + 1;
			var nowMonth = calYear == now.getFullYear() && calMonth == now.getMonth() + 1;
			var head;
			if (picking == "in") head = en ? "Select check-in date" : "체크인 날짜를 고르세요";
			else head = (en ? "Check-in " : "체크인 ") + label(inVal.value) + (en ? " · select check-out date" : " · 체크아웃 날짜를 고르세요");
			if (picking == "in" && inVal.value && outVal.value) {
				head = label(inVal.value) + " ~ " + label(outVal.value) + " · <b>" + nightsOf(inVal.value, outVal.value) + (en ? " night(s)" : "박") + "</b>";
			}
			box.innerHTML =
				'<div class="rp-head"><span class="rp-info">' + head + '</span>'
				+ '<span class="rp-nav"><button type="button" class="rp-prev"' + (nowMonth ? ' disabled' : '') + ' aria-label="이전 달">‹</button>'
				+ '<button type="button" class="rp-next" aria-label="다음 달">›</button></span></div>'
				+ '<div class="rp-months">' + monthHtml(calYear, calMonth) + monthHtml(y2, m2) + '</div>'
				+ '<div class="rp-foot"><button type="button" class="rp-reset">' + (en ? "Reset" : "날짜 초기화") + '</button>'
				+ '<button type="button" class="btn btn-small btn-gold rp-close">' + (en ? "Done" : "완료") + '</button></div>';
		}

		function open(which) {
			// 체크아웃 칸을 눌렀고 체크인이 있으면 체크아웃부터 고르게
			picking = which == "out" && inVal.value ? "out" : "in";
			hoverDay = "";
			var base = inVal.value || todayStr;
			calYear = Number(base.substring(0, 4));
			calMonth = Number(base.substring(5, 7));
			box.hidden = false;
			inText.classList.toggle("on", picking == "in");
			outText.classList.toggle("on", picking == "out");
			draw();
		}

		function close() {
			if (box.hidden) return;
			// 체크인만 고르고 닫으면 체크아웃은 다음 날로 채운다 (기간이 비지 않도록)
			if (inVal.value && (!outVal.value || outVal.value <= inVal.value)) {
				outVal.value = addDays(inVal.value, 1);
			}
			picking = "in";
			box.hidden = true;
			inText.classList.remove("on");
			outText.classList.remove("on");
			showText();
		}

		function pick(day) {
			if (picking == "out" && day > inVal.value) {
				outVal.value = day;
				showText();
				close();
				return;
			}
			// 체크인 고르기 (체크아웃을 고르는 중 체크인보다 이른 날/같은 날을 누르면 체크인을 다시 고름)
			inVal.value = day;
			outVal.value = "";
			picking = "out";
			inText.classList.remove("on");
			outText.classList.add("on");
			showText();
			draw();
		}

		inText.addEventListener("click", function () { open("in"); });
		outText.addEventListener("click", function () { open("out"); });
		// 키보드로 칸에 들어왔을 때 : Enter / Space 로 달력 열기, 글자 입력은 막기
		[inText, outText].forEach(function (el) {
			el.addEventListener("keydown", function (e) {
				if (e.key == "Enter" || e.key == " ") {
					e.preventDefault();
					open(el == inText ? "in" : "out");
				} else if (e.key != "Tab" && e.key != "Escape") {
					e.preventDefault();
				}
			});
			el.addEventListener("paste", function (e) { e.preventDefault(); });
		});

		box.addEventListener("click", function (e) {
			var t = e.target;
			if (t.closest(".rp-day") && !t.disabled) {
				pick(t.closest(".rp-day").dataset.day);
			} else if (t.closest(".rp-prev")) {
				calMonth--;
				if (calMonth < 1) { calMonth = 12; calYear--; }
				draw();
			} else if (t.closest(".rp-next")) {
				calMonth++;
				if (calMonth > 12) { calMonth = 1; calYear++; }
				draw();
			} else if (t.closest(".rp-reset")) {
				inVal.value = "";
				outVal.value = "";
				picking = "in";
				showText();
				draw();
			} else if (t.closest(".rp-close")) {
				close();
			}
		});
		// 체크아웃을 고르는 중 마우스를 올리면 기간을 미리 보여줌
		box.addEventListener("mouseover", function (e) {
			var b = e.target.closest(".rp-day");
			if (picking != "out" || !b || b.dataset.day == hoverDay) return;
			hoverDay = b.dataset.day;
			var months = box.querySelectorAll(".rp-day");
			for (var i = 0; i < months.length; i++) {
				var d = months[i].dataset.day;
				months[i].classList.toggle("in-range", d > inVal.value && d < hoverDay);
				months[i].classList.toggle("end", d == hoverDay && d > inVal.value);
			}
		});

		// 바깥을 누르거나 Esc 를 누르면 닫기
		document.addEventListener("mousedown", function (e) {
			if (!box.hidden && !box.contains(e.target) && e.target != inText && e.target != outText) close();
		});
		document.addEventListener("keydown", function (e) {
			if (e.key == "Escape") close();
		});

		showText();
	}
})();
