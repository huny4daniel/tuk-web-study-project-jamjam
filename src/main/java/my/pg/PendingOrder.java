package my.pg;

import java.util.UUID;

import my.model.Reservation;

// 결제 대기 주문. 승인 끝나기 전까지 세션에만 들고 있음 (DB 에는 아직 안 넣음)
public class PendingOrder implements java.io.Serializable {
	private static final long serialVersionUID = 1L;

	public static final String SESSION_PREFIX = "PG_";   // 세션 키 = PG_ + 주문번호

	private final String orderId = UUID.randomUUID().toString();   // 토스에 보내는 주문번호
	private String userId;
	private Reservation res;   // 저장할 예약 (검사 다 끝난 상태)
	private int amount;   // 결제 금액
	private String orderName;
	private int mcId;   // 쓴 쿠폰 (없으면 0)
	private boolean saveGuest;
	private String backQuery;   // 실패하면 결제 화면으로 돌아갈 주소

	// 승인 이후 상태
	private boolean paid;
	private String paymentKey;
	private int resId;   // 저장된 예약 번호 (0 이면 아직)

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
