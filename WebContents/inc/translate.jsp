<%@ page pageEncoding="UTF-8" %>
<%-- 영어 모드일 때 footer 에서 include. 화면의 한글을 모아서 영어로 바꿔 끼움 --%>
<script>
(function () {
	var HANGUL = /[가-힣]/;
	var url = "${pageContext.request.contextPath}/lang/translate.jsp";

	document.documentElement.lang = "en";

	// 한 번 번역한 건 브라우저에 기억해 둠 (페이지 넘어가도 다시 안 물어봄)
	var memory = {};
	try { memory = JSON.parse(sessionStorage.getItem("JAMJAM_EN") || "{}"); } catch (e) { memory = {}; }
	var busy = 0;

	// 팝업처럼 나중에 생긴 부분도 번역할 수 있게 열어둠
	window.jamjamTranslate = function (root) {
		translateArea(root, false);
	};
	translateArea(document.body, true);

function translateArea(root, withTitle) {
	var items = [];

	// 한글 들어간 글자 조각 다 모으기 (스크립트 안 글자는 빼고)
	var walker = document.createTreeWalker(root, NodeFilter.SHOW_TEXT, {
		acceptNode: function (node) {
			var p = node.parentNode.nodeName;
			if (p == "SCRIPT" || p == "STYLE" || p == "TEXTAREA") return NodeFilter.FILTER_REJECT;
			return HANGUL.test(node.nodeValue) ? NodeFilter.FILTER_ACCEPT : NodeFilter.FILTER_REJECT;
		}
	});
	while (walker.nextNode()) {
		var v = walker.currentNode.nodeValue;
		items.push({ el: walker.currentNode, attr: null, key: v.replace(/\s+/g, " ").trim(),
				pre: /^\s/.test(v) ? " " : "", post: /\s$/.test(v) ? " " : "" });
	}
	// 입력칸 안내 문구, 버튼 글자도
	var els = root.querySelectorAll("[placeholder], [title], img[alt], input[type=submit], input[type=button]");
	for (var i = 0; i < els.length; i++) {
		var names = ["placeholder", "title", "alt", "value"];
		for (var j = 0; j < names.length; j++) {
			var a = els[i].getAttribute(names[j]);
			if (a && HANGUL.test(a) && !(names[j] == "value" && els[i].type != "submit" && els[i].type != "button")) {
				items.push({ el: els[i], attr: names[j], key: a.replace(/\s+/g, " ").trim(), pre: "", post: "" });
			}
		}
	}
	if (withTitle && HANGUL.test(document.title)) {
		items.push({ el: null, attr: "title", key: document.title, pre: "", post: "" });
	}

	// 카드 이름은 AI 말고 직접 바꿈
	var CARDS = { "신한카드": "Shinhan Card", "국민카드": "KB Card", "삼성카드": "Samsung Card", "현대카드": "Hyundai Card",
			"롯데카드": "Lotte Card", "하나카드": "Hana Card", "우리카드": "Woori Card", "BC카드": "BC Card" };
	function cardEn(all, dot, company, last4, rest) {
		rest = (rest || "").replace("일시불", "Pay in full").replace(/(\d+)개월/, "$1 months");
		for (var name in CARDS) rest = rest.replace(name, CARDS[name]);
		return (dot || "") + (CARDS[company] || company) + " ****" + last4 + rest;
	}

	// 숫자 들어간 짧은 문구는 규칙으로 바로 바꿈 (AI 안 거침)
	var RULES = [
		[/^(· )?(\S+카드) \*{4}(\d{4})( [·\/] .+| \(.+\))?$/, cardEn],
		[/^(\d+)장$/, "$1"],
		[/^([\d,]+)원(~?)$/, "KRW $1$2"],
		[/^([\d,]+)원 결제하기$/, "Pay KRW $1"],
		[/^(\d+)평 \((\d+)㎡\)$/, "$1 pyeong ($2㎡)"],
		[/^(\d+)평 · (\d+)㎡$/, "$1 pyeong · $2㎡"],
		[/^(\d+)평$/, "$1 pyeong"],
		[/^ROOM (\d+)호$/, "ROOM $1"],
		[/^(\d+)호$/, "Room $1"],
		[/^기준 (\d+)인 \(최대 (\d+)인\) · 침대 (\d+)개 ·$/, "Standard $1 · Max $2 guests · $3 bed(s) ·"],
		[/^기준 (\d+)인 \/ 최대 (\d+)인$/, "Standard $1 / Max $2 guests"],
		[/^(\d+)개$/, "$1"],
		[/^(\d+)명$/, "$1 guests"],
		[/^(\d+)박$/, "$1 night(s)"],
		[/^최대 (\d+)인$/, "Max $1 guests"],
		[/^인원 \(최대 (\d+)명\)$/, "Guests (max $1)"],
		[/^\/ 1박 \(기준 (\d+)인\)$/, "/ night (for $1)"],
		[/^기준 인원 초과 시 1인당 1박 \+([\d,]+)원$/, "+KRW $1 per extra guest per night"],
		[/^(\d+)% 할인$/, "$1% off"],
		[/^\((\d+)\)$/, "($1)"],
		[/^· 리뷰 (\d+)개 · 누적 예약 (\d+)건$/, "· $1 reviews · $2 bookings"],
		[/^투숙객 리뷰 \((\d+)\)$/, "Guest Reviews ($1)"],
		[/^객실 요금 \((\d+)박\)$/, "Room charge ($1 night(s))"],
		[/^인원 추가 \((\d+)명\)$/, "Extra guests ($1)"],
		[/^([+−])([\d,]+)원$/, "$1KRW $2"],
		[/^쿠폰 할인 \((\d+)%\)$/, "Coupon discount ($1%)"],
		[/^정가 ([\d,]+)원에서 (\d+)% 할인$/, "$2% off the list price of KRW $1"],
		[/^\(기준 (\d+)명 \/ 최대 (\d+)명\)$/, "(standard $1 / max $2 guests)"],
		[/^(\d+)건$/, "$1"],
		[/^· 예약일 (.+)$/, "· Booked $1"],
		[/^· 가입일 (.+)$/, "· Joined $1"],
		[/^(\S+ ~ \S+) 숙박$/, "Stay $1"],
		[/^· 쿠폰 (\S+) 적용$/, "· Coupon $1 applied"],
		[/^쿠폰 (\S+)$/, "Coupon $1"],
		[/^(\S+) (\d+)호$/, "$1 Room $2"],
		[/^(.+) 예약 마감$/, "Booked $1"],
		[/^쿠폰 \(내 쿠폰함 (\d+)장\)$/, "Coupons (you have $1)"],
		[/^기준 (\d+)인 \(최대 (\d+)인\) · 침대 (\d+)개 ·$/, "Standard $1 · Max $2 guests · $3 bed(s) ·"],
		[/^기준 (\d+)인 \(최대 (\d+)인\) · 온돌 \(요\) ·$/, "Standard $1 · Max $2 guests · Ondol floor bedding ·"],
		[/^침대 (\d+)개$/, "$1 bed(s)"],
		[/^(.+) · 침대 (\d+)개$/, "$1 · $2 bed(s)"]
	];
	for (var i = 0; i < items.length; i++) {
		var key = items[i].key;
		if (memory[key]) continue;
		for (var r = 0; r < RULES.length; r++) {
			if (RULES[r][0].test(key)) {
				memory[key] = key.replace(RULES[r][0], RULES[r][1]);
				break;
			}
		}
	}

	// 번역 있는 것만 바꿔 끼우기 (앞뒤 공백 유지)
	function apply() {
		for (var i = 0; i < items.length; i++) {
			var it = items[i];
			var en = memory[it.key];
			if (!en) continue;
			if (it.el == null) document.title = en;
			else if (it.attr == null) it.el.nodeValue = it.pre + en + it.post;
			else it.el.setAttribute(it.attr, en);
		}
	}
	apply();

	// 아직 번역 없는 것만 서버로
	var todo = [];
	for (var i = 0; i < items.length; i++) {
		if (!memory[items[i].key] && todo.indexOf(items[i].key) < 0) todo.push(items[i].key);
	}
	if (todo.length == 0) return;
	document.documentElement.classList.add("translating");   // 번역 중에는 살짝 흐리게 (깜빡임 줄이기)

	// 40개씩 나눠 보냄
	for (var start = 0; start < todo.length; start += 40) {
		var batch = todo.slice(start, start + 40);
		var body = new URLSearchParams();
		for (var k = 0; k < batch.length; k++) body.append("t", batch[k]);
		busy++;
		sendBatch(batch, body);
	}

	async function sendBatch(batch, body) {
		try {
			const response = await fetch(url, { method: "POST", body: body });
			const enList = await response.json();
			for (var k = 0; k < batch.length; k++) {
				if (enList[k] && enList[k] != batch[k]) memory[batch[k]] = enList[k];
			}
			try { sessionStorage.setItem("JAMJAM_EN", JSON.stringify(memory)); } catch (e) {}
			apply();
		} catch (error) {   // 실패하면 한글 그대로 둠
		} finally {
			busy--;
			if (busy == 0) document.documentElement.classList.remove("translating");
		}
	}
}
})();
</script>
