// 인원 고르기 패널 (성인/어린이 +, -). data-guest-picker 붙은 곳에 자동으로 붙음
(function () {
	var openOne = null;   // 지금 열린 패널 (하나만 열리게)

	// 팝업처럼 나중에 생긴 곳에도 다시 붙일 수 있게
	window.setupGuestPickers = function (root) {
		var list = (root || document).querySelectorAll("[data-guest-picker]");
		for (var i = 0; i < list.length; i++) {
			if (!list[i].gpReady) setup(list[i]);
		}
	};

	function setup(el) {
		el.gpReady = true;
		// 실제 값은 hidden input 에 들어감 (guests = 전체 인원)
		var guestsInput = el.querySelector("input[name=guests]");
		var childInput = el.querySelector("input[name=children]");
		var toggle = el.querySelector(".gp-toggle");
		var max = Number(el.dataset.max || 5);
		var langBox = el.closest("[data-lang]");
		var en = langBox != null && langBox.dataset.lang == "en";

		var adults, kids;

		// hidden 값에서 성인/어린이 수 읽기
		function readValues() {
			var total = Number(guestsInput.value) || 1;
			var c = Number(childInput.value) || 0;
			if (c < 0 || c >= total) c = 0;
			adults = total - c;
			kids = c;
		}

		var panel = document.createElement("div");
		panel.className = "guest-panel";
		panel.hidden = true;
		el.appendChild(panel);

		// 버튼에 보이는 글자
		function text(a, c) {
			if (en) return a + (a > 1 ? " adults" : " adult") + (c > 0 ? " · " + c + (c > 1 ? " children" : " child") : "");
			return "성인 " + a + "명" + (c > 0 ? " · 어린이 " + c + "명" : "");
		}
		function showToggle() {
			readValues();
			toggle.textContent = text(adults, kids);
		}

		// 한 줄 ( 이름 | - 숫자 + )
		function rowHtml(kind, name, desc, n, minusOff, plusOff) {
			return '<div class="gp-row">'
				+ '<div class="gp-name"><b>' + name + '</b><span>' + desc + '</span></div>'
				+ '<div class="gp-step">'
				+ '<button type="button" class="gp-minus" data-kind="' + kind + '" aria-label="' + name + (en ? " −1" : " 1명 빼기") + '"' + (minusOff ? ' disabled' : '') + '>−</button>'
				+ '<span class="gp-num" aria-live="polite">' + n + '</span>'
				+ '<button type="button" class="gp-plus" data-kind="' + kind + '" aria-label="' + name + (en ? " +1" : " 1명 더하기") + '"' + (plusOff ? ' disabled' : '') + '>+</button>'
				+ '</div></div>';
		}

		function draw() {
			var full = adults + kids >= max;   // 최대 인원 차면 + 막음
			panel.innerHTML =
				rowHtml("adult", en ? "Adults" : "성인", en ? "Age 13+" : "만 13세 이상", adults, adults <= 1, full)
				+ rowHtml("child", en ? "Children" : "어린이", en ? "Age 12 and under · breakfast half price" : "만 12세 이하 · 숙박 추가 요금 없음, 조식 반값", kids, kids <= 0, full)
				+ '<p class="gp-note">' + (en ? "1 room · up to " + max + " guests in total" : "객실 1개 · 성인과 어린이 합쳐 최대 " + max + "명") + '</p>'
				+ '<div class="gp-foot">'
				+ '<button type="button" class="btn btn-small btn-line gp-cancel">' + (en ? "Cancel" : "취소") + '</button>'
				+ '<button type="button" class="btn btn-small btn-gold gp-done">' + (en ? "Done" : "완료") + '</button>'
				+ '</div>';
		}

		function open() {
			if (openOne && openOne != el) openOne.gpClose(true);
			readValues();
			draw();
			panel.hidden = false;
			toggle.classList.add("on");
			toggle.setAttribute("aria-expanded", "true");
			openOne = el;
		}

		// keep 이면 바꾼 값 저장, 아니면 취소
		function close(keep) {
			if (panel.hidden) return;
			panel.hidden = true;
			toggle.classList.remove("on");
			toggle.setAttribute("aria-expanded", "false");
			if (openOne == el) openOne = null;
			if (keep && (String(adults + kids) != guestsInput.value || String(kids) != childInput.value)) {
				guestsInput.value = adults + kids;
				childInput.value = kids;
				showToggle();
				guestsInput.dispatchEvent(new Event("change"));   // 금액 다시 계산하라고 알림
			}
		}
		el.gpClose = close;

		toggle.setAttribute("aria-haspopup", "true");
		toggle.setAttribute("aria-expanded", "false");
		toggle.addEventListener("click", function () {
			if (panel.hidden) open();
			else close(true);
		});

		panel.addEventListener("click", function (e) {
			var b = e.target.closest(".gp-minus, .gp-plus");
			if (b && !b.disabled) {
				var plus = b.classList.contains("gp-plus");
				var kind = b.dataset.kind;
				if (kind == "adult") adults += plus ? 1 : -1;
				else kids += plus ? 1 : -1;
				draw();
				// 누른 버튼이 막히면 반대 버튼으로 포커스
				var again = panel.querySelector((plus ? ".gp-plus" : ".gp-minus") + "[data-kind=" + kind + "]");
				if (again.disabled) again = panel.querySelector((plus ? ".gp-minus" : ".gp-plus") + "[data-kind=" + kind + "]");
				again.focus();
			} else if (e.target.closest(".gp-done")) {
				close(true);
				toggle.focus();
			} else if (e.target.closest(".gp-cancel")) {
				close(false);
				toggle.focus();
			}
		});

		showToggle();
	}

	// 바깥 누르면 저장하고 닫기, Esc 는 취소
	document.addEventListener("mousedown", function (e) {
		if (openOne && !openOne.contains(e.target)) openOne.gpClose(true);
	});
	document.addEventListener("keydown", function (e) {
		if (e.key == "Escape" && openOne) openOne.gpClose(false);
	});

	setupGuestPickers(document);
})();
