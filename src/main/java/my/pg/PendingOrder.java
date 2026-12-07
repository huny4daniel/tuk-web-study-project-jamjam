package my.pg;

import java.util.UUID;

import my.model.Reservation;

// 결제 대기 중인 주문 (카드 결제창을 여는 동안 세션에 "PG_" + orderId 로 보관)
//   reserve/reserve.jsp 에서 검사를 모두 마친 예약 내용을 담아 두고,
//   토스페이먼츠 결제 승인이 끝나면 PaymentServlet 이 꺼내서 예약을 저장한다.
//   승인 전에는 DB 에 아무것도 저장하지 않는다 (결제창을 닫으면 그냥 사라짐)
public class PendingOrder implements java.io.Serializable {
	private static final long serialVersionUID = 1L;

	public static final String SESSION_PREFIX = "PG_";

	private final String orderId = UUID.randomUUID().toString();   // 토스페이먼츠 주문번호 (6~64자, 영문·숫자·-·_)
	private String userId;           // 결제하는 회원
	private Reservation res;         // 저장할 예약 (payMethod, payDetail 까지 채워 둠, payDetail 은 승인 후 다시 채움)
	private int amount;              // 결제 금액 (승인 때 이 금액과 같은지 확인)
	private String orderName;        // 결제창에 보이는 상품 이름 (예 : 디럭스 2박)
	private int mcId;                // 쓴 쿠폰함 쿠폰 번호 (안 썼으면 0)
	private boolean saveGuest;       // [이 투숙객 저장] 체크
	private String cardCompanyCode;  // 간편결제 : 등록한 카드의 카드사 코드 (일반결제면 null)
	private String cardLabel;        // 간편결제 : 등록한 카드 이름 (예 : 신한카드 ****1234)
	private String backQuery;        // 결제를 취소했을 때 돌아갈 결제 화면 주소의 ? 뒤 부분

	// 승인 결과
	private boolean paid;            // 토스페이먼츠 승인 완료
	private String paymentKey;       // 토스페이먼츠 결제 키 (승인·취소에 씀)
	private int resId;               // 저장한 예약 번호 (0 이면 아직 저장 전)

	public String getOrderId() {
		return orderId;
	}
	public String getUserId() {
		return userId;
	}
	public void setUserId(String userId) {
		this.userId = userId;
	}
	public Reservation getRes() {
		return res;
	}
	public void setRes(Reservation res) {
		this.res = res;
	}
	public int getAmount() {
		return amount;
	}
	public void setAmount(int amount) {
		this.amount = amount;
	}
	public String getOrderName() {
		return orderName;
	}
	public void setOrderName(String orderName) {
		this.orderName = orderName;
	}
	public int getMcId() {
		return mcId;
	}
	public void setMcId(int mcId) {
		this.mcId = mcId;
	}
	public boolean isSaveGuest() {
		return saveGuest;
	}
	public void setSaveGuest(boolean saveGuest) {
		this.saveGuest = saveGuest;
	}
	public String getCardCompanyCode() {
		return cardCompanyCode;
	}
	public void setCardCompanyCode(String cardCompanyCode) {
		this.cardCompanyCode = cardCompanyCode;
	}
	public String getCardLabel() {
		return cardLabel;
	}
	public void setCardLabel(String cardLabel) {
		this.cardLabel = cardLabel;
	}
	public String getBackQuery() {
		return backQuery;
	}
	public void setBackQuery(String backQuery) {
		this.backQuery = backQuery;
	}
	public boolean isPaid() {
		return paid;
	}
	public void setPaid(boolean paid) {
		this.paid = paid;
	}
	public String getPaymentKey() {
		return paymentKey;
	}
	public void setPaymentKey(String paymentKey) {
		this.paymentKey = paymentKey;
	}
	public int getResId() {
		return resId;
	}
	public void setResId(int resId) {
		this.resId = resId;
	}
}
