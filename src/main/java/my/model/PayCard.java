package my.model;

// 간편결제용 등록 카드 (카드번호는 끝 4자리만)
public class PayCard {
	public static final String[] COMPANIES = { "신한카드", "국민카드", "삼성카드", "현대카드", "롯데카드", "하나카드", "우리카드", "BC카드" };

	// 토스 응답에 오는 카드사 코드 (위 카드사 순서랑 맞춰둠)
	public static final String[] TOSS_CODES = { "41", "11", "51", "61", "71", "21", "33", "31" };

	// 폼에서 이상한 카드사 이름 넘어오면 막으려고
	public static boolean isCompany(String company) {
		for (String c : COMPANIES) {
			if (c.equals(company)) {
				return true;
			}
		}
		return false;
	}

	// 일반결제 확인서에 카드사 이름 표시용
	public static String companyOfTossCode(String code) {
		for (int i = 0; i < TOSS_CODES.length; i++) {
			if (TOSS_CODES[i].equals(code)) {
				return COMPANIES[i];
			}
		}
		if ("W1".equals(code)) {
			return "우리카드";
		}
		return "카드";
	}

	// 숫자 4개인지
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
	private String userId;
	private String cardCompany;
	private String cardName;
	private String last4;
	private boolean defaultCard;

	// 예) 신한카드 ****1234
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
