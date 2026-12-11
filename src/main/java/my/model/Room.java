package my.model;

// 객실 한 개 (room 테이블 한 줄) + 화면에서 쓰는 계산들
public class Room {
	public static final int BREAKFAST_PRICE = 20000;   // 조식 1인 1박
	public static final int CHILD_BREAKFAST_PRICE = BREAKFAST_PRICE / 2;   // 어린이는 반값

	public static int breakfastPerNight(int adults, int children) {
		return adults * BREAKFAST_PRICE + children * CHILD_BREAKFAST_PRICE;
	}

	// 전망 추가 요금 (시티뷰는 기본)
	public static final String[] VIEW_TYPES = { "시티뷰", "파크뷰", "오션뷰" };
	public static int viewPrice(String viewType) {
		if ("오션뷰".equals(viewType)) return 50000;
		if ("파크뷰".equals(viewType)) return 20000;
		return 0;
	}

	private int roomId;
	private String roomType;
	private String roomNo;
	private int roomSize;
	private int price;
	private int discountRate;
	private int capacity;
	private int baseGuests;
	private int extraPrice;
	private int bedCount;
	private String viewType;
	private String amenities;
	private String description;
	private byte[] photoData;
	private String photoType;
	private double avgRating;
	private int reviewCount;
	private int resCount;
	private boolean singleView;   // 유형에 전망이 하나뿐이면 전망 요금 안 받음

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
	public int getRoomSize() {
		return roomSize;
	}
	public void setRoomSize(int roomSize) {
		this.roomSize = roomSize;
	}
	// 평 → ㎡
	public int getRoomSizeM2() {
		return (int) Math.round(roomSize * 3.3058);
	}
	public int getPrice() {
		return price;
	}
	public void setPrice(int price) {
		this.price = price;
	}
	public int getDiscountRate() {
		return discountRate;
	}
	public void setDiscountRate(int discountRate) {
		this.discountRate = discountRate;
	}
	public int getCapacity() {
		return capacity;
	}
	public void setCapacity(int capacity) {
		this.capacity = capacity;
	}
	public int getBaseGuests() {
		return baseGuests;
	}
	public void setBaseGuests(int baseGuests) {
		this.baseGuests = baseGuests;
	}
	public int getExtraPrice() {
		return extraPrice;
	}
	public void setExtraPrice(int extraPrice) {
		this.extraPrice = extraPrice;
	}
	public int getBedCount() {
		return bedCount;
	}
	public void setBedCount(int bedCount) {
		this.bedCount = bedCount;
	}
	public String getViewType() {
		return viewType;
	}
	public void setViewType(String viewType) {
		this.viewType = viewType;
	}
	public String getAmenities() {
		return amenities;
	}
	public void setAmenities(String amenities) {
		this.amenities = amenities;
	}
	public String getDescription() {
		return description;
	}
	public void setDescription(String description) {
		this.description = description;
	}
	public byte[] getPhotoData() {
		return photoData;
	}
	public void setPhotoData(byte[] photoData) {
		this.photoData = photoData;
	}
	public String getPhotoType() {
		return photoType;
	}
	public void setPhotoType(String photoType) {
		this.photoType = photoType;
	}
	public double getAvgRating() {
		return avgRating;
	}
	public void setAvgRating(double avgRating) {
		this.avgRating = avgRating;
	}
	public int getReviewCount() {
		return reviewCount;
	}
	public void setReviewCount(int reviewCount) {
		this.reviewCount = reviewCount;
	}
	public int getResCount() {
		return resCount;
	}
	public void setResCount(int resCount) {
		this.resCount = resCount;
	}

	// 주소에 한글 유형 넣을 때
	public String getTypeParam() {
		try {
			return java.net.URLEncoder.encode(roomType, "UTF-8");
		} catch (java.io.UnsupportedEncodingException e) {
			return roomType;
		}
	}

	public String getBedLabel() {
		if (bedCount == 0) {
			return "온돌 (요)";
		}
		return "침대 " + bedCount + "개";
	}

	public boolean hasAmenity(String name) {
		return amenities != null && amenities.contains(name);
	}

	// 객실 소개에 나오는 "이런 분께 추천" 문구
	public String getRecommend() {
		if (bedCount == 0) {
			return "바닥 생활이 편한 어르신 동반 가족, 한옥 감성을 좋아하는 분";
		}
		if (hasAmenity("스파")) {
			return "기념일·허니문 커플, 둘만의 조용한 휴식";
		}
		if (hasAmenity("안마의자") || hasAmenity("킹베드")) {
			return "출장·혼자만의 휴식, 넓은 침대를 원하는 커플";
		}
		if (hasAmenity("복층")) {
			return "친구 모임, 영화 보며 쉬고 싶은 일행";
		}
		if (hasAmenity("테라스")) {
			return "바다를 보며 쉬고 싶은 커플, 노을을 좋아하는 분";
		}
		if (hasAmenity("주방") && capacity >= 5) {
			return "아이와 함께하는 가족, 여럿이 함께하는 장기 투숙";
		}
		if (hasAmenity("주방")) {
			return "특별한 날, 최고급 공간에서의 휴식";
		}
		if (hasAmenity("거실")) {
			return "넉넉한 공간을 원하는 가족·일행";
		}
		if (baseGuests >= 3) {
			return "세 명이 함께하는 친구 여행, 아이 동반 가족";
		}
		if (bedCount >= 2) {
			return "침대를 따로 쓰고 싶은 친구·동료 2인 여행";
		}
		if (hasAmenity("욕조")) {
			return "욕조에서 쉬고 싶은 커플, 3인 여행";
		}
		return "혼자 또는 둘이 떠나는 실속 여행";
	}

	// 할인가
	public int getSalePrice() {
		return price * (100 - discountRate) / 100;
	}

	public int getViewPrice() {
		return viewPriceOf(viewType);
	}

	public boolean isSingleView() {
		return singleView;
	}
	public void setSingleView(boolean singleView) {
		this.singleView = singleView;
	}

	public int viewPriceOf(String view) {
		return singleView ? 0 : viewPrice(view);
	}

	// 할인가 + 전망 요금
	public int getViewSalePrice() {
		return getSalePrice() + getViewPrice();
	}

	// 기준 인원 넘는 사람 수 × 1인 추가 요금
	public int getExtraGuestPrice(int guests) {
		int extraGuests = guests - baseGuests;
		if (extraGuests < 0) {
			extraGuests = 0;
		}
		return extraGuests * extraPrice;
	}

	// 1박 요금 (guests 는 성인 수만 넘김)
	public int getNightPrice(int guests) {
		return getViewSalePrice() + getExtraGuestPrice(guests);
	}

	// 사진 없을 때 보여줄 기본 그림 이름
	public String getTypeImage() {
		if ("스탠다드".equals(roomType)) return "standard";
		if ("스탠다드 트윈".equals(roomType)) return "standard-twin";
		if ("슈페리어 트리플".equals(roomType)) return "superior-triple";
		if ("디럭스".equals(roomType)) return "deluxe";
		if ("디럭스 테라스".equals(roomType)) return "deluxe-terrace";
		if ("이그제큐티브 킹".equals(roomType)) return "executive-king";
		if ("패밀리".equals(roomType)) return "family";
		if ("한실 온돌".equals(roomType)) return "ondol";
		if ("복층 로프트".equals(roomType)) return "loft";
		if ("주니어 스위트".equals(roomType)) return "junior-suite";
		if ("스파 스위트".equals(roomType)) return "spa-suite";
		if ("로열 스위트".equals(roomType)) return "royal-suite";
		return null;
	}

	public String getViewImage() {
		if ("오션뷰".equals(viewType)) return "ocean";
		if ("파크뷰".equals(viewType)) return "park";
		return "city";
	}
}
