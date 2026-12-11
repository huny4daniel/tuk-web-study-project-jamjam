<%@ page pageEncoding="UTF-8" %>
<%@ page import="java.sql.*,java.time.*,java.time.temporal.ChronoUnit,my.util.*,my.dao.*,my.model.*" %>

<%-- 결제 화면(payForm)이랑 예약 처리(reserve) 둘 다 include 해서 같은 검사·금액 계산을 씀 --%>
<%
	String roomType = request.getParameter("roomType");
	String checkIn = request.getParameter("checkIn") == null ? "" : request.getParameter("checkIn");
	String checkOut = request.getParameter("checkOut") == null ? "" : request.getParameter("checkOut");
	String viewType = request.getParameter("viewType");
	String prefView = request.getParameter("prefView");
	boolean breakfastOn = !"0".equals(request.getParameter("breakfast"));   // 조식은 기본 포함, 0 이면 뺌
	String mcIdStr = request.getParameter("mcId");   // 고른 쿠폰 (쿠폰함 번호)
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

		// 'yyyy-MM-dd' 아니면 여기서 예외 → 아래 catch
		LocalDate inDate = LocalDate.parse(checkIn);
		LocalDate outDate = LocalDate.parse(checkOut);
		nights = ChronoUnit.DAYS.between(inDate, outDate);   // 박 수

		if (inDate.isBefore(LocalDate.now())) {
			checkError = "지난 날짜는 예약할 수 없습니다.";
		} else if (nights < 1) {
			checkError = "체크아웃은 체크인 다음 날 이후여야 합니다.";
		} else if (guests < 1) {
			checkError = "인원을 1명 이상 선택하세요.";
		} else if (children < 0 || children >= guests) {
			checkError = "성인은 1명 이상이어야 합니다.";
		} else {
			type = new RoomDao().selectType(checkConn, roomType, checkIn, checkOut, guests);   // 이 기간에 남은 방 다시 셈
			if (type == null) {
				checkError = "선택한 인원(" + guests + "명)이 묵을 수 있는 객실 유형이 아닙니다.";
			} else if (type.isSoldOut()) {
				checkError = "선택한 기간에 남은 " + roomType + " 객실이 없습니다. 다른 날짜나 객실 유형을 선택해 주세요.";
			} else {
				// 전망 안 골랐으면 방 먼저 달력에서 넘어온 전망 → 그것도 없으면 남은 전망 아무거나
				if ((viewType == null || viewType.equals("")) && prefView != null && type.freeRoomOf(prefView) != null) {
					viewType = prefView;
				}
				if (viewType == null || viewType.equals("")) {
					viewType = type.getFirstFreeView();
				}
				room = type.freeRoomOf(viewType);   // 그 전망 남은 방 중 제일 낮은 호실
				if (room == null) {
					checkError = type.hasView(viewType)
							? "선택한 기간에 " + viewType + " 객실이 모두 찼습니다. 다른 전망을 선택해 주세요."
							: "선택한 전망은 이 객실 유형에 없습니다.";   // 사용자 입력은 메시지에 안 넣음
				}
			}
		}

		MemberCouponDao mcDao = new MemberCouponDao();
		usableCoupons = mcDao.selectUsable(checkConn, (String) session.getAttribute("LOGIN"));
		// 쿠폰은 본인 것인지, 쓸 수 있는지 다시 확인
		if (checkError == null && mcId != 0) {
			coupon = mcDao.selectById(checkConn, mcId);
			if (coupon == null || !coupon.getUserId().equals(session.getAttribute("LOGIN")) || !coupon.isUsable()) {
				checkError = "사용할 수 없는 쿠폰입니다. (이미 썼거나 사용 기간이 아님)";
				coupon = null;
			}
		}

		// 금액 계산
		if (checkError == null) {
			nightPrice = room.getNightPrice(guests - children);   // 어린이는 인원 추가 요금 없음
			roomTotal = nightPrice * (int) nights;
			payTotal = roomTotal;
			if (coupon != null) {
				payTotal = roomTotal * (100 - coupon.getDiscountRate()) / 100;   // 쿠폰은 객실 요금에만
			}
			couponDiscount = roomTotal - payTotal;
			breakfastCount = breakfastOn ? guests : 0;
			breakfastTotal = breakfastOn ? Room.breakfastPerNight(guests - children, children) * (int) nights : 0;   // 조식은 쿠폰 할인 없이 따로 더함
			payTotal += breakfastTotal;
		}
	} catch (java.time.format.DateTimeParseException e) {
		checkError = "체크인과 체크아웃 날짜를 선택하세요.";
	} catch (NumberFormatException e) {
		checkError = "인원 또는 쿠폰 값이 올바르지 않습니다.";
	} finally {
		JdbcUtil.close(checkConn);
	}
%>
