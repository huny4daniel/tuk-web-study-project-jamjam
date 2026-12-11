package my.model;

// 쿠폰 원본 (관리자가 만드는 쿠폰)
public class Coupon {
	private String couponCode;
	private String couponName;
	private int discountRate;
	private String startDate;
	private String endDate;
	private String issueType;   // 가입축하(자동) / 다운로드 / 지급
	private int issuedCount;   // 몇 명한테 나갔는지 (화면용)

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
	public String getIssueType() {
		return issueType;
	}
	public void setIssueType(String issueType) {
		this.issueType = issueType;
	}
	public int getIssuedCount() {
		return issuedCount;
	}
	public void setIssuedCount(int issuedCount) {
		this.issuedCount = issuedCount;
	}
}
