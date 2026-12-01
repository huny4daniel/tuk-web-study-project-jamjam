<%@ page pageEncoding="UTF-8" %>
<%@ page import="java.sql.*,java.time.*,java.time.temporal.ChronoUnit,my.util.*,my.dao.*,my.model.*" %>
<%--
	예약 검사 + 객실 배정 + 금액 계산 조각 (결제 화면 reserve/payForm.jsp 와 예약 처리 reserve/reserve.jsp 에서 같이 include)
	결제 화면에서 보여준 금액과 실제로 저장되는 금액이 항상 같도록 한 곳에서 계산한다.
	화면에서 이미 검사했어도 처리 페이지에서 한 번 더 검사하기 위해 두 곳 모두에서 include 한다.

	★ 손님은 호실이 아니라 객실 유형(roomType) + 옵션(전망 viewType, 조식 breakfast)을 고른다.
	  그 유형·전망에서 그 기간에 비어 있는 방 중 호실 번호가 가장 낮은 방을 자동으로 배정한다 (RoomType.freeRoomOf).
	  전망을 안 보냈으면 남은 방이 있는 전망 중 가장 싼 전망을 고른다.

	이 조각이 만드는 변수 (include 한 페이지에서 바로 쓸 수 있음, 같은 이름의 변수를 또 만들면 안 됨)
	  roomType, checkIn, checkOut, guests, mcId : 폼에서 받은 값 (mcId : 고른 쿠폰함 쿠폰 번호, 안 골랐으면 0)
	  guests      : 총 투숙 인원 (성인 + 어린이). 객실 최대 인원 검사는 이 값으로
	  children    : 그중 어린이 수 (안 보냈으면 0). 성인 수 = guests - children (1명 이상)
	  viewType    : 고른 전망 (시티뷰 / 파크뷰 / 오션뷰)
	  breakfastOn : 조식 포함으로 골랐나? (breakfast=1)
	  type        : 객실 유형 정보 RoomType (전망별 빈 방 수, 배정될 방)
	  room        : 배정할 객실 (그 유형·전망의 빈 방 중 호실 번호가 가장 낮은 방)
	  nights      : 몇 박
	  nightPrice  : 1박 요금 = 할인가 + 전망 요금 + 인원 추가 요금 (Room.getNightPrice, 어린이는 추가 요금 없어서 성인 수로 계산)
	  roomTotal   : 1박 요금 x 박 수 (쿠폰 적용 전)
	  coupon      : 적용한 쿠폰함 쿠폰 MemberCoupon (없으면 null)
	  usableCoupons : 이 회원이 지금 쓸 수 있는 쿠폰 목록 (결제 화면 선택 칸용)
	  breakfastCount : 조식 인원 (조식 포함이면 투숙 인원 전원, 아니면 0)
	  breakfastTotal : 조식 금액 = (성인 x Room.BREAKFAST_PRICE + 어린이 x 반값) x 박 수 (Room.breakfastPerNight, 쿠폰 할인 없음)
	  payTotal    : 최종 결제 금액 = roomTotal x (100 - 쿠폰 할인율) / 100 + breakfastTotal
	  couponDiscount : 쿠폰으로 깎인 금액
	  checkError  : 문제가 있으면 오류 메시지, 없으면 null
--%>
<%
	String roomType = request.getParameter("roomType");
	String checkIn = request.getParameter("checkIn") == null ? "" : request.getParameter("checkIn");
	String checkOut = request.getParameter("checkOut") == null ? "" : request.getParameter("checkOut");
	String viewType = request.getParameter("viewType");
	// 팝업에서 보고 있던 전망 (결제 화면 처음 열 때 기본 선택값으로만 씀, 그 전망에 빈 방이 없으면 무시)
	String prefView = request.getParameter("prefView");
	// 조식은 기본이 '포함' : breakfast=0 을 보냈을 때만 미포함
	boolean breakfastOn = !"0".equals(request.getParameter("breakfast"));
	String mcIdStr = request.getParameter("mcId");
	int guests = 0, children = 0, mcId = 0;

	RoomType type = null;
	Room room = null;
	long nights = 0;
	int nightPrice = 0, roomTotal = 0, payTotal = 0, couponDiscount = 0, breakfastCount = 0, breakfastTotal = 0;
	MemberCoupon coupon = null;
	java.util.List<MemberCoupon> usableCoupons = null;
	String checkError = null;

	Connection checkConn = ConnectionProvider.getConnection();
	try {
		guests = Integer.parseInt(request.getParameter("guests"));
		String childrenStr = request.getParameter("children");
		children = (childrenStr == null || childrenStr.equals("")) ? 0 : Integer.parseInt(childrenStr);
		mcId = (mcIdStr == null || mcIdStr.equals("")) ? 0 : Integer.parseInt(mcIdStr);

		// ① 날짜 / 인원 검사
		LocalDate inDate = LocalDate.parse(checkIn);
		LocalDate outDate = LocalDate.parse(checkOut);
		nights = ChronoUnit.DAYS.between(inDate, outDate);   // 몇 박인지

		if (inDate.isBefore(LocalDate.now())) {
			checkError = "지난 날짜는 예약할 수 없습니다.";
		} else if (nights < 1) {
			checkError = "체크아웃은 체크인 다음 날 이후여야 합니다.";
		} else if (guests < 1) {
			checkError = "인원을 1명 이상 선택하세요.";
		} else if (children < 0 || children >= guests) {
			checkError = "성인은 1명 이상이어야 합니다.";   // 어린이만 묵을 수 없음
		} else {
			// ② 객실 유형 : 그 인원이 묵을 수 있는 객실만 모아서 전망별 빈 방을 센다
			type = new RoomDao().selectType(checkConn, roomType, checkIn, checkOut, guests);
			if (type == null) {
				checkError = "선택한 인원(" + guests + "명)이 묵을 수 있는 객실 유형이 아닙니다.";
			} else if (type.isSoldOut()) {
				checkError = "선택한 기간에 남은 " + roomType + " 객실이 없습니다. 다른 날짜나 객실 유형을 선택해 주세요.";
			} else {
				// ③ 전망 옵션 → 객실 자동 배정 (그 전망에 빈 방이 없으면 고를 수 없음)
				if ((viewType == null || viewType.equals("")) && prefView != null && type.freeRoomOf(prefView) != null) {
					viewType = prefView;
				}
				if (viewType == null || viewType.equals("")) {
					viewType = type.getFirstFreeView();
				}
				room = type.freeRoomOf(viewType);
				if (room == null) {
					checkError = type.hasView(viewType)
							? "선택한 기간에 " + viewType + " 객실이 모두 찼습니다. 다른 전망을 선택해 주세요."
							: "이 객실 유형에는 " + viewType + " 객실이 없습니다.";
				}
			}
		}

		// ④ 쿠폰 확인 (고른 경우에만) : 내 쿠폰함의 쿠폰이고, 안 썼고, 오늘이 사용 기간 안이어야 함
		MemberCouponDao mcDao = new MemberCouponDao();
		usableCoupons = mcDao.selectUsable(checkConn, (String) session.getAttribute("LOGIN"));
		if (checkError == null && mcId != 0) {
			coupon = mcDao.selectById(checkConn, mcId);
			if (coupon == null || !coupon.getUserId().equals(session.getAttribute("LOGIN")) || !coupon.isUsable()) {
				checkError = "사용할 수 없는 쿠폰입니다. (이미 썼거나 사용 기간이 아님)";
				coupon = null;
			}
		}

		// ⑤ 금액 계산
		if (checkError == null) {
			nightPrice = room.getNightPrice(guests - children);   // 할인가 + 전망 요금 + 인원 추가 요금 (어린이는 추가 요금 없음 → 성인 수로)
			roomTotal = nightPrice * (int) nights;
			payTotal = roomTotal;
			if (coupon != null) {
				payTotal = roomTotal * (100 - coupon.getDiscountRate()) / 100;
			}
			couponDiscount = roomTotal - payTotal;
			// 조식 옵션 : 투숙 인원 전원, 쿠폰과 상관없이 정가로 더한다 (쿠폰은 객실 요금에만 적용). 어린이는 반값
			breakfastCount = breakfastOn ? guests : 0;
			breakfastTotal = breakfastOn ? Room.breakfastPerNight(guests - children, children) * (int) nights : 0;
			payTotal += breakfastTotal;
		}
	} catch (java.time.format.DateTimeParseException e) {
		checkError = "체크인과 체크아웃 날짜를 선택하세요.";   // 날짜를 비워서 보낸 경우
	} catch (NumberFormatException e) {
		checkError = "인원 또는 쿠폰 값이 올바르지 않습니다.";
	} finally {
		JdbcUtil.close(checkConn);
	}
%>
