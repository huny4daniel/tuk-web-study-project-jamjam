/* =========================================================
   인원 선택 패널 (메인 검색 띠, 객실 예약 목록, 객실 상세 예약 폼, 객실 팝업 달력)
   인원 칸을 누르면 아래에 작은 패널이 열리고 성인·어린이 수를 [−] [+] 로 고른 뒤 [완료] 를 누른다.
   [취소] 나 Esc 는 바꾸기 전 값으로 되돌리고, 패널 바깥을 누르면 [완료] 와 같다.

   서버로 보내는 값 (hidden 칸 두 개)
     guests   : 총 투숙 인원 = 성인 + 어린이 (객실 최대 인원 검사는 이 값으로, 예전 select 와 같은 이름)
     children : 그중 어린이 수 (어린이는 인원 추가 요금 없음, 조식 반값 → inc/reserveCheck.jsp)
   성인은 1명 이상, 성인 + 어린이는 data-max(5) 명까지.

   사용법 (HTML) : 패널 내용은 이 스크립트가 만든다
     <div class="guest-picker" data-guest-picker data-max="5">
       <button type="button" class="gp-toggle"></button>
       <input type="hidden" name="guests" value="2">
       <input type="hidden" name="children" value="0">
     </div>
   - 값이 바뀌면 guests 칸에 change 이벤트를 보낸다 → 예전 select 의 onchange="calc()" 를 guests 칸에 그대로 달면 된다
   - 나중에 fetch 로 넣은 HTML(객실 팝업) 은 setupGuestPickers(그 영역) 을 불러서 연결한다
   ========================================================= */
(function () {
	var openOne = null;   // 지금 열려 있는 패널 (한 번에 하나만)

	window.setupGuestPickers = function (root) {
		var list = (root || document).querySelectorAll("[data-guest-picker]");
		for (var i = 0; i < list.length; i++) {
			if (!list[i].gpReady) setup(list[i]);
		}
	};

	function setup(el) {
		el.gpReady = true;   // 같은 칸을 두 번 연결하지 않도록
		var guestsInput = el.querySelector("input[name=guests]");
		var childInput = el.querySelector("input[name=children]");
		var toggle = el.querySelector(".gp-toggle");
		var max = Number(el.dataset.max || 5);
		var langBox = el.closest("[data-lang]");
		var en = langBox != null && langBox.dataset.lang == "en";

		// 패널에서 고르는 중인 값 (완료 전)
		var adults, kids;

		// hidden 칸 값 → 성인·어린이 수 (잘못된 값이면 성인 1명부터)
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

		function text(a, c) {
			if (en) return a + (a > 1 ? " adults" : " adult") + (c > 0 ? " · " + c + (c > 1 ? " children" : " child") : "");
			return "성인 " + a + "명" + (c > 0 ? " · 어린이 " + c + "명" : "");
		}
		function showToggle() {
			readValues();
			toggle.textContent = text(adults, kids);
		}

		// 한 줄 : 이름 + 설명 + [−] 수 [+]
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
			var full = adults + kids >= max;   // 총 인원이 최대면 둘 다 [+] 막기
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

		// keep = true 면 고른 값을 저장(완료), false 면 버림(취소)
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
				// hidden 칸은 값을 바꿔도 change 이벤트가 안 생겨서 직접 보낸다 (예상 금액 다시 계산 등)
				guestsInput.dispatchEvent(new Event("change"));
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
				// 다시 그려도 키보드 위치 유지 (막힌 버튼이면 같은 줄의 다른 버튼으로)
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

	// 바깥을 누르면 고른 값으로 닫기, Esc 는 취소
	document.addEventListener("mousedown", function (e) {
		if (openOne && !openOne.contains(e.target)) openOne.gpClose(true);
	});
	document.addEventListener("keydown", function (e) {
		if (e.key == "Escape" && openOne) openOne.gpClose(false);
	});

	setupGuestPickers(document);
})();
