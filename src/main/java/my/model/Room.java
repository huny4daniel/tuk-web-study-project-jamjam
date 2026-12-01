package my.model;

// 객실 정보 (room 테이블 한 줄 + 목록 화면용 통계값)
public class Room {
	// 조식 옵션 : 결제 화면에서 [조식 포함]을 고르면 1인 1박 이 가격이 더해진다 (가격을 바꾸려면 여기만 고치면 됨)
	public static final int BREAKFAST_PRICE = 20000;
	// 어린이 조식은 성인의 반값 (어린이는 숙박 인원 추가 요금이 없고, 조식만 반값)
	public static final int CHILD_BREAKFAST_PRICE = BREAKFAST_PRICE / 2;

	// 조식 1박 금액 = 성인 수 x 성인 조식 요금 + 어린이 수 x 어린이 조식 요금
	//   예) 성인 2명 + 어린이 1명 -> 2 x 20,000 + 1 x 10,000 = 50,000원 (1박)
	public static int breakfastPerNight(int adults, int children) {
		return adults * BREAKFAST_PRICE + children * CHILD_BREAKFAST_PRICE;
	}

	// 전망 옵션 : 전망별 1박 추가 요금 (시티뷰 기본). 결제 화면에서 전망을 고르면 객실 요금에 더해진다
	public static final String[] VIEW_TYPES = { "시티뷰", "파크뷰", "오션뷰" };   // 화면에 보여주는 순서 (싼 것부터)
	public static int viewPrice(String viewType) {
		if ("오션뷰".equals(viewType)) return 50000;
		if ("파크뷰".equals(viewType)) return 20000;
		return 0;
	}

	private int roomId;
	private String roomType;
	private String roomNo;
	private int roomSize;       // 객실 크기 (평)
	private int price;
	private int discountRate;
	private int capacity;
	private int baseGuests;     // 기준 인원 (이 인원까지는 기본 요금)
	private int extraPrice;     // 기준 인원을 넘는 1명당 1박 추가 요금
	private int bedCount;
	private String viewType;    // 전망 (오션뷰 / 시티뷰 / 파크뷰)
	private String amenities;
	private String description;
	private byte[] photoData;   // 사진 파일 내용 그대로 (DB 의 LONGBLOB)
	private String photoType;   // 사진 종류 (image/jpeg, image/png ...)
	// 아래 3개는 테이블 컬럼이 아니라 select 할 때 계산해서 채우는 값
	private double avgRating;
	private int reviewCount;
	private int resCount;
	private boolean singleView;  // 이 객실 유형에 전망이 한 종류뿐인가? (그러면 전망 추가 요금 없음)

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
	// 평 -> 제곱미터 (1평 = 약 3.3058㎡, 반올림) : JSP 에서 ${room.roomSizeM2}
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

	// 주소에 붙일 객실 유형 이름 (한글·띄어쓰기를 %EB%94... 로 바꿈) : JSP 에서 roomDetail.jsp?roomType=${room.typeParam}
	public String getTypeParam() {
		try {
			return java.net.URLEncoder.encode(roomType, "UTF-8");
		} catch (java.io.UnsupportedEncodingException e) {
			return roomType;
		}
	}

	// 침대 표시 글자 : 한실 온돌처럼 침대가 없으면(0개) "온돌 (요)" (JSP 에서 ${room.bedLabel})
	public String getBedLabel() {
		if (bedCount == 0) {
			return "온돌 (요)";
		}
		return "침대 " + bedCount + "개";
	}

	// 편의시설에 이 이름이 들어 있나? ("WiFi,TV,욕조" 에서 "욕조" 찾기)
	public boolean hasAmenity(String name) {
		return amenities != null && amenities.contains(name);
	}

	// ★ 추천 대상 (객실 유형 페이지 room/typeList.jsp 에서 ${type.room.recommend})
	//   DB 에 따로 저장하지 않고 인원·침대·편의시설로 정한다 → 관리자가 객실 정보를 바꾸면 추천도 따라 바뀜
	//   위에서부터 먼저 맞는 조건 하나를 쓴다 (특별한 시설 → 인원 순)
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

	// 할인이 적용된 1박 가격 (JSP에서 ${room.salePrice} 로 사용)
	public int getSalePrice() {
		return price * (100 - discountRate) / 100;
	}

	// 이 객실 전망의 1박 추가 요금 (JSP 에서 ${room.viewPrice})
	public int getViewPrice() {
		return viewPriceOf(viewType);
	}

	public boolean isSingleView() {
		return singleView;
	}
	public void setSingleView(boolean singleView) {
		this.singleView = singleView;
	}

	// 이 객실 유형에서 그 전망을 고를 때의 1박 추가 요금
	//   전망이 한 종류뿐인 유형(예 : 오션뷰만 있는 스위트)은 고를 전망이 없으므로 추가 요금 0원
	public int viewPriceOf(String view) {
		return singleView ? 0 : viewPrice(view);
	}

	// 전망 요금까지 더한 1박 가격 (인원 추가 요금 제외) : 목록·추천에 "1박 OO원~" 으로 보여주는 값
	public int getViewSalePrice() {
		return getSalePrice() + getViewPrice();
	}

	// 기준 인원을 넘는 사람 수 x 1인 추가 요금 (1박)
	public int getExtraGuestPrice(int guests) {
		int extraGuests = guests - baseGuests;
		if (extraGuests < 0) {
			extraGuests = 0;
		}
		return extraGuests * extraPrice;
	}

	// ★ 인원·전망에 따른 1박 요금 = 할인가 + 전망 추가 요금 + (기준 인원을 넘는 사람 수 x 1인 추가 요금)
	//   예) 할인가 100,000원, 오션뷰(+50,000), 기준 2명, 추가 20,000원 -> 3명이면 170,000원
	//   ※ 어린이는 인원 추가 요금이 없으므로 부르는 쪽에서 성인 수(guests - children)를 넘긴다
	public int getNightPrice(int guests) {
		return getViewSalePrice() + getExtraGuestPrice(guests);
	}

	// ★ 기본 사진 : 관리자가 사진을 올리지 않은 객실(photo 가 NULL)은 images/rooms 의 그림을 쓴다.
	//   파일 이름 = 객실 유형 영어 이름 + "-" + 전망 영어 이름 + ".png"   예) 디럭스 + 시티뷰 -> deluxe-city.png
	//   room/photo.jsp 에서 이 이름으로 파일이 있는지 확인하고, 없으면 같은 유형의 다른 전망 그림을 찾는다.

	// 객실 유형 -> 그림 파일 이름 앞부분 (목록에 없는 새 유형이면 null -> 기본 그림 noimage.svg)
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

	// 전망 -> 그림 파일 이름 뒷부분
	public String getViewImage() {
		if ("오션뷰".equals(viewType)) return "ocean";
		if ("파크뷰".equals(viewType)) return "park";
		return "city";
	}
}
