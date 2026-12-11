// 체크인~체크아웃 기간 고르는 달력 (data-range-picker 붙은 폼)
(function () {
	var forms = document.querySelectorAll("[data-range-picker]");
	for (var i = 0; i < forms.length; i++) setup(forms[i]);

	function setup(form) {
		var en = form.dataset.lang == "en";
		var WEEK = en ? ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"] : ["일", "월", "화", "수", "목", "금", "토"];
		var MONTHS = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
		var inText = form.querySelector(".rp-in"), outText = form.querySelector(".rp-out");   // 화면에 보이는 칸
		var inVal = form.checkIn, outVal = form.checkOut;   // 실제로 보내는 값 (yyyy-MM-dd)
		var box = form.querySelector(".range-picker");
		var withYear = form.dataset.short != "yes";   // 짧게 쓰는 곳은 연도 빼고

		var picking = "in";   // 지금 체크인을 고르는지 체크아웃을 고르는지
		var hoverDay = "";   // 마우스 올린 날 (기간 미리보기)
		var now = new Date();
		var todayStr = dateStr(now.getFullYear(), now.getMonth() + 1, now.getDate());
		var calYear, calMonth;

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
		// 두 날짜 사이 박 수
		function nightsOf(a, b) {
			return Math.round((parse(b) - parse(a)) / 86400000);
		}
		// "5월 3일 (토)" 처럼 보여주기
		function label(day, withYear) {
			if (!day) return "";
			var d = parse(day);
			return en ? MONTHS[d.getMonth()] + " " + d.getDate() + (withYear ? ", " + d.getFullYear() : "") + " (" + WEEK[d.getDay()] + ")"
					: (withYear ? d.getFullYear() + "년 " : "") + (d.getMonth() + 1) + "월 " + d.getDate() + "일 (" + WEEK[d.getDay()] + ")";
		}

		function showText() {
			inText.value = label(inVal.value, withYear);
			outText.value = label(outVal.value, withYear);
			form.dispatchEvent(new Event("rangechange"));
		}
		// 마감 날짜 판단은 페이지가 넘겨줌 (없으면 다 가능)
		function blocked(day) {
			return form.rpBlocked ? form.rpBlocked(day) : false;
		}
		function rangeOk(a, b) {
			return form.rpRangeOk ? form.rpRangeOk(a, b) : true;
		}

		function monthHtml(y, m) {
			var title = en ? MONTHS[m - 1] + " " + y : y + "년 " + m + "월";
			var html = '<div class="rp-month"><div class="rp-title">' + title + '</div><div class="rp-grid">';
			for (var w = 0; w < 7; w++) html += '<span class="wk' + (w == 0 ? ' sun' : '') + '">' + WEEK[w] + '</span>';
			var firstDay = new Date(y, m - 1, 1).getDay();
			var lastDate = new Date(y, m, 0).getDate();
			for (var i = 0; i < firstDay; i++) html += '<span></span>';
			var start = inVal.value;
			var end = picking == "out" ? (hoverDay > start ? hoverDay : "") : outVal.value;   // 체크아웃 고르는 중이면 마우스 올린 날까지 미리 칠함
			for (var d = 1; d <= lastDate; d++) {
				var day = dateStr(y, m, d);
				var cls = "rp-day";
				var off = false;
				if (day < todayStr) { cls += " past"; off = true; }
				else if (picking == "out" && start && day > start) { if (!rangeOk(start, day)) { cls += " booked"; off = true; } }   // 중간에 마감 낀 날은 체크아웃 못 고름
				else if (blocked(day)) { cls += " booked"; off = true; }
				if (day == todayStr) cls += " today";
				if (day == start) cls += " start";
				if (end && day == end) cls += " end";
				if (start && end && day > start && day < end) cls += " in-range";
				html += '<button type="button" class="' + cls + '" data-day="' + day + '"' + (off ? ' disabled' : '') + '>' + d + '</button>';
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
			// 둘 다 골랐으면 위에 기간이랑 박 수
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

		function open() {
			picking = "in";
			hoverDay = "";
			var base = inVal.value || todayStr;   // 고른 날 있으면 그 달부터
			calYear = Number(base.substring(0, 4));
			calMonth = Number(base.substring(5, 7));
			box.hidden = false;
			inText.classList.toggle("on", picking == "in");
			outText.classList.toggle("on", picking == "out");
			draw();
		}

		function close() {
			if (box.hidden) return;
			// 체크아웃 안 골랐으면 다음 날로 채움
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
			// 체크인 다음 날 이후면 체크아웃으로, 아니면 체크인 다시 고르기
			if (picking == "out" && day > inVal.value) {
				outVal.value = day;
				showText();
				close();
				return;
			}
			inVal.value = day;
			outVal.value = "";
			picking = "out";
			inText.classList.remove("on");
			outText.classList.add("on");
			showText();
			draw();
		}

		inText.addEventListener("click", function () { open(); });
		outText.addEventListener("click", function () { open(); });
		[inText, outText].forEach(function (el) {
			// 칸에 직접 타자 못 치게 (달력으로만)
			el.addEventListener("keydown", function (e) {
				if (e.key == "Enter" || e.key == " ") {
					e.preventDefault();
					open();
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
		// 체크아웃 고를 때 마우스 따라 기간 미리보기
		box.addEventListener("mouseover", function (e) {
			var b = e.target.closest(".rp-day");
			if (picking != "out" || !b || b.disabled || b.dataset.day == hoverDay) return;
			hoverDay = b.dataset.day;
			var months = box.querySelectorAll(".rp-day");
			for (var i = 0; i < months.length; i++) {
				var d = months[i].dataset.day;
				months[i].classList.toggle("in-range", d > inVal.value && d < hoverDay);
				months[i].classList.toggle("end", d == hoverDay && d > inVal.value);
			}
		});

		// 바깥 누르거나 Esc 면 닫기
		document.addEventListener("mousedown", function (e) {
			if (!box.hidden && !box.contains(e.target) && e.target != inText && e.target != outText) close();
		});
		document.addEventListener("keydown", function (e) {
			if (e.key == "Escape") close();
		});

		form.rpRefresh = showText;   // 페이지 달력에서 날짜 바꿨을 때 칸 글자 맞추기용
		showText();
	}
})();
