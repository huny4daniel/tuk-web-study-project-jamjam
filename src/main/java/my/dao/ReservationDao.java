package my.dao;

import java.sql.*;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;

import my.model.Guest;
import my.model.Reservation;
import my.util.JdbcUtil;

// 예약
public class ReservationDao {

	// 오늘 날짜 'yyyy-MM-dd' (curdate() 대신 자바에서 넘김)
	private static String today() {
		return LocalDate.now().toString();
	}

	private Reservation makeReservation(ResultSet rs) throws SQLException {
		Reservation res = new Reservation();
		res.setResId(rs.getInt("resId"));
		res.setUserId(rs.getString("userId"));
		res.setRoomId(rs.getInt("roomId"));
		res.setRoomType(rs.getString("roomType"));
		res.setRoomNo(rs.getString("roomNo"));
		res.setCheckIn(rs.getString("checkIn"));
		res.setCheckOut(rs.getString("checkOut"));
		res.setGuests(rs.getInt("guests"));
		res.setChildren(rs.getInt("children"));
		res.setTotalPrice(rs.getInt("totalPrice"));
		res.setBreakfastCount(rs.getInt("breakfastCount"));
		res.setBreakfastPrice(rs.getInt("breakfastPrice"));
		res.setCouponCode(rs.getString("couponCode"));
		res.setPayMethod(rs.getString("payMethod"));
		res.setPayDetail(rs.getString("payDetail"));
		res.setRequestNote(rs.getString("requestNote"));
		res.setGuestName(rs.getString("guestName"));
		res.setGuestPhone(rs.getString("guestPhone"));
		res.setStatus(rs.getString("status"));
		res.setReviewed(rs.getInt("reviewed") == 1);
		res.setResDate(rs.getTimestamp("resDate"));
		return res;
	}

	public void insert(Connection conn, Reservation res) throws SQLException {
		PreparedStatement pstmt = null;
		try {
			pstmt = conn.prepareStatement(
					"insert into reservation (userId, roomId, roomType, roomNo, checkIn, checkOut, guests,"
					+ " totalPrice, couponCode, payMethod, payDetail, requestNote, guestName, guestPhone, breakfastCount, breakfastPrice, children, status, reviewed, resDate)"
					+ " values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, '예약완료', 0, now())");   // 처음엔 항상 예약완료
			pstmt.setString(1, res.getUserId());
			pstmt.setInt(2, res.getRoomId());
			pstmt.setString(3, res.getRoomType());
			pstmt.setString(4, res.getRoomNo());
			pstmt.setString(5, res.getCheckIn());
			pstmt.setString(6, res.getCheckOut());
			pstmt.setInt(7, res.getGuests());
			pstmt.setInt(8, res.getTotalPrice());
			pstmt.setString(9, res.getCouponCode());
			pstmt.setString(10, res.getPayMethod());
			pstmt.setString(11, res.getPayDetail());
			pstmt.setString(12, res.getRequestNote());
			pstmt.setString(13, res.getGuestName());
			pstmt.setString(14, res.getGuestPhone());
			pstmt.setInt(15, res.getBreakfastCount());
			pstmt.setInt(16, res.getBreakfastPrice());
			pstmt.setInt(17, res.getChildren());
			pstmt.executeUpdate();
		} finally {
			JdbcUtil.close(pstmt);
		}
	}

	// 예약 저장 + 같이 바뀌는 것들 한 번에 (결제 방식 상관없이 이거 씀)
	public int book(Connection conn, Reservation res, int mcId, boolean saveGuest) throws SQLException {
		insert(conn, res);
		new RoomDao().updateResCount(conn, res.getRoomId(), 1);   // 인기순용 예약 수 +1
		int newResId = selectLatestByUser(conn, res.getUserId()).getResId();   // 방금 넣은 예약 번호
		if (mcId != 0) {   // 쿠폰 썼으면 사용 처리
			new MemberCouponDao().markUsed(conn, mcId, newResId);
		}
		GuestDao guestDao = new GuestDao();
		// 투숙객 저장 체크했으면 목록에 추가 (최대 10명)
		if (saveGuest && !guestDao.exists(conn, res.getUserId(), res.getGuestName(), res.getGuestPhone())
				&& guestDao.selectByUser(conn, res.getUserId()).size() < 10) {
			Guest guest = new Guest();
			guest.setUserId(res.getUserId());
			guest.setName(res.getGuestName());
			guest.setPhone(res.getGuestPhone());
			guest.setRelation("기타");
			guestDao.insert(conn, guest);
		}
		return newResId;
	}

	// 그 방에 기간 겹치는 예약 있는지
	public int countOverlap(Connection conn, int roomId, String checkIn, String checkOut) throws SQLException {
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		try {
			pstmt = conn.prepareStatement(
					"select count(*) from reservation"
					+ " where roomId = ? and status = '예약완료' and checkIn < ? and checkOut > ?");   // 기존 체크인 < 새 체크아웃 and 기존 체크아웃 > 새 체크인
			pstmt.setInt(1, roomId);
			pstmt.setString(2, checkOut);
			pstmt.setString(3, checkIn);
			rs = pstmt.executeQuery();
			rs.next();
			return rs.getInt(1);
		} finally {
			JdbcUtil.close(rs);
			JdbcUtil.close(pstmt);
		}
	}

	private List<Reservation> selectList(Connection conn, String sql, String param1, String param2) throws SQLException {
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		List<Reservation> list = new ArrayList<Reservation>();
		try {
			pstmt = conn.prepareStatement(sql);
			pstmt.setString(1, param1);
			if (param2 != null) {
				pstmt.setString(2, param2);
			}
			rs = pstmt.executeQuery();
			while (rs.next()) {
				list.add(makeReservation(rs));
			}
		} finally {
			JdbcUtil.close(rs);
			JdbcUtil.close(pstmt);
		}
		return list;
	}

	// 방 먼저 달력용 : 그 유형 방들의 앞으로 예약
	public List<Reservation> selectBookedByType(Connection conn, String roomType) throws SQLException {
		List<Integer> roomIds = new ArrayList<Integer>();
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		try {
			pstmt = conn.prepareStatement("select roomId from room where roomType = ?");
			pstmt.setString(1, roomType);
			rs = pstmt.executeQuery();
			while (rs.next()) {
				roomIds.add(rs.getInt("roomId"));
			}
		} finally {
			JdbcUtil.close(rs);
			JdbcUtil.close(pstmt);
		}
		List<Reservation> result = new ArrayList<Reservation>();
		for (Reservation res : selectList(conn, "select * from reservation where status = ? and checkOut > ? order by checkIn", "예약완료", today())) {
			if (roomIds.contains(res.getRoomId())) {   // join 안 쓰고 자바에서 거름
				result.add(res);
			}
		}
		return result;
	}

	public Reservation selectById(Connection conn, int resId) throws SQLException {
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		Reservation res = null;
		try {
			pstmt = conn.prepareStatement("select * from reservation where resId = ?");
			pstmt.setInt(1, resId);
			rs = pstmt.executeQuery();
			if (rs.next()) {
				res = makeReservation(rs);
			}
		} finally {
			JdbcUtil.close(rs);
			JdbcUtil.close(pstmt);
		}
		return res;
	}

	// 방금 저장한 예약 찾을 때
	public Reservation selectLatestByUser(Connection conn, String userId) throws SQLException {
		List<Reservation> list = selectList(conn,
				"select * from reservation where userId = ? order by resId desc limit 1", userId, null);
		return list.size() == 0 ? null : list.get(0);
	}

	// 마이페이지 내 예약 (최근 예약이 위로)
	public List<Reservation> selectByUser(Connection conn, String userId) throws SQLException {
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		List<Reservation> list = new ArrayList<Reservation>();
		try {
			pstmt = conn.prepareStatement("select * from reservation where userId = ? order by resDate desc, resId desc");
			pstmt.setString(1, userId);
			rs = pstmt.executeQuery();
			while (rs.next()) {
				list.add(makeReservation(rs));
			}
		} finally {
			JdbcUtil.close(rs);
			JdbcUtil.close(pstmt);
		}
		return list;
	}

	// 관리자 예약 목록 (상태로 거르기, 최근 예약이 위로)
	public List<Reservation> selectAll(Connection conn, String status) throws SQLException {
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		List<Reservation> list = new ArrayList<Reservation>();
		try {
			if (status == null || status.equals("")) {
				pstmt = conn.prepareStatement("select * from reservation order by resDate desc, resId desc");
			} else {
				pstmt = conn.prepareStatement("select * from reservation where status = ? order by resDate desc, resId desc");
				pstmt.setString(1, status);
			}
			rs = pstmt.executeQuery();
			while (rs.next()) {
				list.add(makeReservation(rs));
			}
		} finally {
			JdbcUtil.close(rs);
			JdbcUtil.close(pstmt);
		}
		return list;
	}

	// 대시보드 오늘 체크인
	public List<Reservation> selectTodayCheckIn(Connection conn) throws SQLException {
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		List<Reservation> list = new ArrayList<Reservation>();
		try {
			pstmt = conn.prepareStatement(
					"select * from reservation where status = '예약완료' and checkIn = ? order by roomNo");
			pstmt.setString(1, today());
			rs = pstmt.executeQuery();
			while (rs.next()) {
				list.add(makeReservation(rs));
			}
		} finally {
			JdbcUtil.close(rs);
			JdbcUtil.close(pstmt);
		}
		return list;
	}

	// 오늘 아침 조식 인원 = 어젯밤 묵은 예약들
	public int countBreakfastToday(Connection conn) throws SQLException {
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		int total = 0;
		try {
			pstmt = conn.prepareStatement("select breakfastCount from reservation"
					+ " where status = '예약완료' and checkIn < ? and checkOut >= ?");
			pstmt.setString(1, today());
			pstmt.setString(2, today());
			rs = pstmt.executeQuery();
			while (rs.next()) {
				total += rs.getInt("breakfastCount");
			}
			return total;
		} finally {
			JdbcUtil.close(rs);
			JdbcUtil.close(pstmt);
		}
	}

	// 대시보드 "투숙 예정"
	public int countUpcoming(Connection conn) throws SQLException {
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		try {
			pstmt = conn.prepareStatement("select count(*) from reservation where status = '예약완료' and checkOut > ?");
			pstmt.setString(1, today());
			rs = pstmt.executeQuery();
			rs.next();
			return rs.getInt(1);
		} finally {
			JdbcUtil.close(rs);
			JdbcUtil.close(pstmt);
		}
	}

	// 객실 삭제 전에 확인 (남은 예약 있으면 못 지움)
	public int countActiveByRoom(Connection conn, int roomId) throws SQLException {
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		try {
			pstmt = conn.prepareStatement(
					"select count(*) from reservation where roomId = ? and status = '예약완료' and checkOut > ?");
			pstmt.setInt(1, roomId);
			pstmt.setString(2, today());
			rs = pstmt.executeQuery();
			rs.next();
			return rs.getInt(1);
		} finally {
			JdbcUtil.close(rs);
			JdbcUtil.close(pstmt);
		}
	}

	// 회원 탈퇴 전에 확인
	public int countActiveByUser(Connection conn, String userId) throws SQLException {
		return selectList(conn,
				"select * from reservation where userId = ? and status = '예약완료' and checkOut > ?",
				userId, today()).size();
	}

	public void updateStatus(Connection conn, int resId, String status) throws SQLException {
		PreparedStatement pstmt = null;
		try {
			pstmt = conn.prepareStatement("update reservation set status = ? where resId = ?");
			pstmt.setString(1, status);
			pstmt.setInt(2, resId);
			pstmt.executeUpdate();
		} finally {
			JdbcUtil.close(pstmt);
		}
	}

	// 리뷰 쓰면 1 → 두 번 못 씀
	public void updateReviewed(Connection conn, int resId) throws SQLException {
		PreparedStatement pstmt = null;
		try {
			pstmt = conn.prepareStatement("update reservation set reviewed = 1 where resId = ?");
			pstmt.setInt(1, resId);
			pstmt.executeUpdate();
		} finally {
			JdbcUtil.close(pstmt);
		}
	}
}
