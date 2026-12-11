package my.model;

import java.time.LocalDate;
import java.util.Date;

// 내 쿠폰함의 쿠폰 한 장
public class MemberCoupon {
	private int mcId;
	private String userId;
	private String couponCode;
	private String couponName;
	private int discountRate;
	private String startDate;
	private String endDate;   // 받을 때 원본에서 복사해 온 값
	private boolean used;   // 사용했는지
	private int usedResId;   // 어느 예약에 썼는지 (취소하면 돌려주려고)
	private Date issueDate;

	// 날짜는 'yyyy-MM-dd' 글자라 compareTo 로 비교해도 됨
	public boolean isExpired() {
		return endDate.compareTo(LocalDate.now().toString()) < 0;
	}
	public boolean isNotStarted() {
		return startDate.compareTo(LocalDate.now().toString()) > 0;
	}
	// 지금 쓸 수 있는 쿠폰인지
	public boolean isUsable() {
		return !used && !isExpired() && !isNotStarted();
	}
	public String getStatusLabel() {
		if (used)          return "사용 완료";
		if (isExpired())   return "기간 만료";
		if (isNotStarted()) return "사용 기간 전";
		return "사용 가능";
	}

	public int getMcId() {
		return mcId;
	}
	public void setMcId(int mcId) {
		this.mcId = mcId;
	}
	public String getUserId() {
		return userId;
	}
	public void setUserId(String userId) {
		this.userId = userId;
	}
	public String getCouponCode() {
		return couponCode;
	}
	public void setCouponCode(String couponCode) {
		this.couponCode = couponCode;
	}
	public String getCouponName() {
		return couponName;
	}
	public void setCouponName(String couponName) {
		this.couponName = couponName;
	}
	public int getDiscountRate() {
		return discountRate;
	}
	public void setDiscountRate(int discountRate) {
		this.discountRate = discountRate;
	}
	public String getStartDate() {
		return startDate;
	}
	public void setStartDate(String startDate) {
		this.startDate = startDate;
	}
	public String getEndDate() {
		return endDate;
	}
	public void setEndDate(String endDate) {
		this.endDate = endDate;
	}
	public boolean isUsed() {
		return used;
	}
	public void setUsed(boolean used) {
		this.used = used;
	}
	public int getUsedResId() {
		return usedResId;
	}
	public void setUsedResId(int usedResId) {
		this.usedResId = usedResId;
	}
	public Date getIssueDate() {
		return issueDate;
	}
	public void setIssueDate(Date issueDate) {
		this.issueDate = issueDate;
	}
}
