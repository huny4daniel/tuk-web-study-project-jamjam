package my.model;

// 회원이 등록해 둔 결제수단 (pay_card 테이블 한 줄)
// ※ 카드번호 전체, 유효기간, CVC 는 받지도 저장하지도 않는다 (끝 4자리만)
//   실제 카드 정보는 결제할 때 토스페이먼츠 결제창에서 입력한다 (간편결제 = 등록한 카드의 카드사 결제창을 바로 연다)
public class PayCard {
	// 등록할 수 있는 카드사 (결제 화면 payForm.jsp 의 카드사 목록과 같게 유지)
	public static final String[] COMPANIES = { "신한카드", "국민카드", "삼성카드", "현대카드", "롯데카드", "하나카드", "우리카드", "BC카드" };

	// 토스페이먼츠 카드사 코드 (COMPANIES 와 같은 순서) : 간편결제 때 이 코드로 그 카드사 결제창을 바로 연다
	//   신한 41, 국민 11, 삼성 51, 현대 61, 롯데 71, 하나 21, 우리 33, BC 31 (docs.tosspayments.com/codes/org-codes)
	public static final String[] TOSS_CODES = { "41", "11", "51", "61", "71", "21", "33", "31" };

	// 카드사 이름 → 토스페이먼츠 카드사 코드 (모르는 카드사면 null)
	public static String tossCodeOf(String company) {
		for (int i = 0; i < COMPANIES.length; i++) {
			if (COMPANIES[i].equals(company)) {
				return TOSS_CODES[i];
			}
		}
		return null;
	}

	// 토스페이먼츠 카드사 코드 → 카드사 이름 (승인 결과의 발급사 코드를 글자로, 모르는 코드면 "카드")
	public static String companyOfTossCode(String code) {
		for (int i = 0; i < TOSS_CODES.length; i++) {
			if (TOSS_CODES[i].equals(code)) {
				return COMPANIES[i];
			}
		}
		if ("W1".equals(code)) {
			return "우리카드";   // 우리카드(우리 매입)는 응답에만 나오는 코드
		}
		return "카드";
	}

	// 카드 번호 끝 4자리가 맞나? (정확히 4글자이고 모두 숫자)
	//   한 글자씩 꺼내서 '0' ~ '9' 사이인지 본다 (정규식 대신 반복문)
	public static boolean isLast4(String s) {
		if (s == null || s.length() != 4) {
			return false;
		}
		for (int i = 0; i < s.length(); i++) {
			char ch = s.charAt(i);
			if (ch < '0' || ch > '9') {
				return false;
			}
		}
		return true;
	}

	private int cardId;
	private String userId;       // 등록한 회원
	private String cardCompany;  // 카드사
	private String cardName;     // 별칭 (예 : 여행용)
	private String last4;        // 카드번호 끝 4자리
	private boolean defaultCard; // 결제 화면에서 먼저 선택되는 기본 카드 (컬럼 이름은 isDefault)

	// 화면에 보여줄 이름 (예 : "신한카드 ****1234")
	public String getLabel() {
		return cardCompany + " ****" + last4;
	}

	public int getCardId() {
		return cardId;
	}
	public void setCardId(int cardId) {
		this.cardId = cardId;
	}
	public String getUserId() {
		return userId;
	}
	public void setUserId(String userId) {
		this.userId = userId;
	}
	public String getCardCompany() {
		return cardCompany;
	}
	public void setCardCompany(String cardCompany) {
		this.cardCompany = cardCompany;
	}
	public String getCardName() {
		return cardName;
	}
	public void setCardName(String cardName) {
		this.cardName = cardName;
	}
	public String getLast4() {
		return last4;
	}
	public void setLast4(String last4) {
		this.last4 = last4;
	}
	public boolean isDefaultCard() {
		return defaultCard;
	}
	public void setDefaultCard(boolean defaultCard) {
		this.defaultCard = defaultCard;
	}
}
