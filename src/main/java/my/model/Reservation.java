package my.model;

import java.time.LocalDate;
import java.util.Date;

// 예약 한 건 (결제 대기 중엔 세션에 들어가서 Serializable)
public class Reservation implements java.io.Serializable {
	private int resId;
	private String userId;
	private int roomId;
	private String roomType;   // 객실 이름은 join 안 하려고 같이 저장
	private String roomNo;
	private String checkIn;   // 'yyyy-MM-dd'
	private String checkOut;
	private int guests;   // 어린이 포함 전체 인원
	private int children;
	private int totalPrice;   // 조식까지 다 더한 최종 금액
	private int breakfastCount;   // 조식 먹는 인원 (안 먹으면 0)
	private int breakfastPrice;
	private String couponCode;
	private String payMethod;
	private String payDetail;   // 카드사, 입금자명 같은 것
	private String requestNote;
	private String guestName;
	private String guestPhone;
	private String status;   // 예약완료 / 취소
	private boolean reviewed;   // 리뷰 썼는지
	private Date resDate;

	// 체크아웃 날짜 지났으면 숙박 끝
	public boolean isFinished() {
		return checkOut.compareTo(LocalDate.now().toString()) <= 0;
	}

	// 체크인 날짜 됐으면 시작
	public boolean isStarted() {
		return checkIn.compareTo(LocalDate.now().toString()) <= 0;
	}

	// 화면에 보여줄 상태 이름
	public String getStatusLabel() {
		if (status.equals("취소")) return "취소";
		if (isFinished())          return "이용 완료";
		if (isStarted())           return "투숙 중";
		return "예약 완료";
	}

	// 체크인 전까지만 취소 가능
	public boolean isCancelable() {
		return status.equals("예약완료") && !isStarted();
	}

	// 숙박 끝났고 아직 리뷰 안 썼을 때만
	public boolean isReviewable() {
		return status.equals("예약완료") && isFinished() && !reviewed;
	}

	public int getResId() {
		return resId;
	}
	public void setResId(int resId) {
		this.resId = resId;
	}
	public String getUserId() {
		return userId;
	}
	public void setUserId(String userId) {
		this.userId = userId;
	}
	public int getRoomId() {
		return roomId;
	}
	public void setRoomId(int roomId) {
		this.roomId = roomId;
	}
	public String getRoomType() {
		return roomType;
	}
	public void setRoomType(String roomType) {
		this.roomType = roomType;
	}
	public String getRoomNo() {
		return roomNo;
	}
	public void setRoomNo(String roomNo) {
		this.roomNo = roomNo;
	}
	public String getCheckIn() {
		return checkIn;
	}
	public void setCheckIn(String checkIn) {
		this.checkIn = checkIn;
	}
	public String getCheckOut() {
		return checkOut;
	}
	public void setCheckOut(String checkOut) {
		this.checkOut = checkOut;
	}
	public int getGuests() {
		return guests;
	}
	public void setGuests(int guests) {
		this.guests = guests;
	}
	public int getChildren() {
		return children;
	}
	public void setChildren(int children) {
		this.children = children;
	}
	public int getAdults() {
		return guests - children;
	}
	public int getTotalPrice() {
		return totalPrice;
	}
	public void setTotalPrice(int totalPrice) {
		this.totalPrice = totalPrice;
	}
	public int getBreakfastCount() {
		return breakfastCount;
	}
	public void setBreakfastCount(int breakfastCount) {
		this.breakfastCount = breakfastCount;
	}
	public int getBreakfastPrice() {
		return breakfastPrice;
	}
	public void setBreakfastPrice(int breakfastPrice) {
		this.breakfastPrice = breakfastPrice;
	}
	public String getCouponCode() {
		return couponCode;
	}
	public void setCouponCode(String couponCode) {
		this.couponCode = couponCode;
	}
	public String getPayMethod() {
		return payMethod;
	}
	public void setPayMethod(String payMethod) {
		this.payMethod = payMethod;
	}
	public String getPayDetail() {
		return payDetail;
	}
	public void setPayDetail(String payDetail) {
		this.payDetail = payDetail;
	}
	public String getRequestNote() {
		return requestNote;
	}
	public void setRequestNote(String requestNote) {
		this.requestNote = requestNote;
	}
	public String getGuestName() {
		return guestName;
	}
	public void setGuestName(String guestName) {
		this.guestName = guestName;
	}
	public String getGuestPhone() {
		return guestPhone;
	}
	public void setGuestPhone(String guestPhone) {
		this.guestPhone = guestPhone;
	}
	public String getStatus() {
		return status;
	}
	public void setStatus(String status) {
		this.status = status;
	}
	public boolean isReviewed() {
		return reviewed;
	}
	public void setReviewed(boolean reviewed) {
		this.reviewed = reviewed;
	}
	public Date getResDate() {
		return resDate;
	}
	public void setResDate(Date resDate) {
		this.resDate = resDate;
	}
}
