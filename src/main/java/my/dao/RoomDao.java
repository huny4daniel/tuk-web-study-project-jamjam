package my.dao;

import java.sql.*;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;

import my.model.Room;
import my.model.RoomType;
import my.util.JdbcUtil;

// room 테이블 담당 DAO
public class RoomDao {

	// 사진(photo)은 크기가 커서 목록에서는 빼고 가져온다. 사진은 selectPhoto() 로 따로.
	private static final String COLUMNS =
			"roomId, roomType, roomNo, roomSize, price, discountRate, capacity, baseGuests, extraPrice, bedCount,"
			+ " viewType, amenities, description, avgRating, reviewCount, resCount";

	// 호실 번호 오름차순 : '1001호' 가 '201호' 보다 앞에 오지 않도록 글자 수가 짧은 것(층이 낮은 것)부터
	private static final String ORDER_BY_ROOM_NO = " order by length(roomNo), roomNo";

	// ResultSet 한 줄 -> Room 객체 (여러 메서드에서 같이 쓰려고 따로 뺌)
	private Room makeRoom(ResultSet rs) throws SQLException {
		Room room = new Room();
		room.setRoomId(rs.getInt("roomId"));
		room.setRoomType(rs.getString("roomType"));
		room.setRoomNo(rs.getString("roomNo"));
		room.setRoomSize(rs.getInt("roomSize"));
		room.setPrice(rs.getInt("price"));
		room.setDiscountRate(rs.getInt("discountRate"));
		room.setCapacity(rs.getInt("capacity"));
		room.setBaseGuests(rs.getInt("baseGuests"));
		room.setExtraPrice(rs.getInt("extraPrice"));
		room.setBedCount(rs.getInt("bedCount"));
		room.setViewType(rs.getString("viewType"));
		room.setAmenities(rs.getString("amenities"));
		room.setDescription(rs.getString("description"));
		room.setAvgRating(rs.getDouble("avgRating"));
		room.setReviewCount(rs.getInt("reviewCount"));
		room.setResCount(rs.getInt("resCount"));
		return room;
	}

	// SQL 하나를 실행해서 Room 목록으로 (param 이 있으면 ? 하나를 그 값으로 채움, 없으면 null)
	private List<Room> selectRooms(Connection conn, String sql, String param) throws SQLException {
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		List<Room> list = new ArrayList<Room>();
		try {
			pstmt = conn.prepareStatement(sql);
			if (param != null) {
				pstmt.setString(1, param);
			}
			rs = pstmt.executeQuery();
			while (rs.next()) {
				list.add(makeRoom(rs));
			}
		} finally {
			JdbcUtil.close(rs);
			JdbcUtil.close(pstmt);
		}
		markSingleView(conn, list);
		return list;
	}

	// 같은 유형에 전망이 한 종류뿐인 객실 표시 (그런 유형은 전망 추가 요금을 받지 않음, Room.getViewPrice)
	//   모든 객실의 (유형, 전망) 을 읽어서 유형마다 전망 목록을 만들고, 목록의 개수가 1 이면 한 종류
	//   예) 스탠다드 : [시티뷰, 파크뷰] → 2종류 / 패밀리 : [파크뷰] → 1종류
	//   (select 안의 서브쿼리 count(distinct ...) 대신 수업 방식인 select + 반복문 + HashMap 으로 센다)
	private void markSingleView(Connection conn, List<Room> rooms) throws SQLException {
		HashMap<String, ArrayList<String>> views = new HashMap<String, ArrayList<String>>();   // 유형 → 전망 목록
		Statement stmt = null;
		ResultSet rs = null;
		try {
			stmt = conn.createStatement();
			rs = stmt.executeQuery("select roomType, viewType from room");
			while (rs.next()) {
				String type = rs.getString("roomType");
				String view = rs.getString("viewType");
				ArrayList<String> list = views.get(type);
				if (list == null) {
					list = new ArrayList<String>();
					views.put(type, list);
				}
				if (!list.contains(view)) {
					list.add(view);   // 처음 보는 전망만 추가
				}
			}
		} finally {
			JdbcUtil.close(rs);
			JdbcUtil.close(stmt);
		}
		for (Room room : rooms) {
			ArrayList<String> list = views.get(room.getRoomType());
			room.setSingleView(list != null && list.size() == 1);
		}
	}

	// 그 기간에 '예약완료' 예약이 있는 객실 번호(roomId)들
	//   겹치는 조건 : 기존 체크인 < 새 체크아웃 그리고 기존 체크아웃 > 새 체크인 (ReservationDao.countOverlap 과 같음)
	//   날짜가 없으면(null) 빈 목록 → 모든 객실이 빈 방
	//   같은 객실이 여러 번 들어 있어도 contains() 로 확인만 하므로 상관없다
	private List<Integer> selectBookedRoomIds(Connection conn, String checkIn, String checkOut) throws SQLException {
		List<Integer> ids = new ArrayList<Integer>();
		if (checkIn == null || checkOut == null) {
			return ids;
		}
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		try {
			pstmt = conn.prepareStatement("select roomId from reservation"
					+ " where status = '예약완료' and checkIn < ? and checkOut > ?");
			pstmt.setString(1, checkOut);
			pstmt.setString(2, checkIn);
			rs = pstmt.executeQuery();
			while (rs.next()) {
				ids.add(rs.getInt("roomId"));
			}
		} finally {
			JdbcUtil.close(rs);
			JdbcUtil.close(pstmt);
		}
		return ids;
	}

	// ★ 객실 유형 목록 : 객실을 유형(roomType)별로 묶고, 그 기간에 빈 방 수를 센다
	//   guests 명이 묵을 수 없는 객실(최대 인원 < guests)은 뺀다 → 그런 객실만 있는 유형은 목록에 안 나옴
	//   checkIn / checkOut 이 null 이면 날짜 상관없이 모든 객실을 빈 방으로 본다 (메인 화면 인기 객실용)
	//   객실을 호실 번호 순서로 넣으므로 RoomType.freeRoomOf(전망) 이 '배정될 방' (빈 방 중 가장 낮은 번호)
	public List<RoomType> selectTypes(Connection conn, String checkIn, String checkOut, int guests) throws SQLException {
		List<Integer> booked = selectBookedRoomIds(conn, checkIn, checkOut);
		LinkedHashMap<String, RoomType> map = new LinkedHashMap<String, RoomType>();
		for (Room room : selectRooms(conn, "select " + COLUMNS + " from room" + ORDER_BY_ROOM_NO, null)) {
			if (room.getCapacity() < guests) {
				continue;
			}
			RoomType type = map.get(room.getRoomType());
			if (type == null) {
				type = new RoomType();
				map.put(room.getRoomType(), type);
			}
			type.add(room, !booked.contains(room.getRoomId()));
		}
		return new ArrayList<RoomType>(map.values());
	}

	// 객실 유형 하나 (없거나 인원이 맞는 객실이 없으면 null) : 결제 화면에서 전망별 빈 방, 배정할 방을 찾을 때
	public RoomType selectType(Connection conn, String roomType, String checkIn, String checkOut, int guests) throws SQLException {
		for (RoomType type : selectTypes(conn, checkIn, checkOut, guests)) {
			if (type.getRoomType().equals(roomType)) {
				return type;
			}
		}
		return null;
	}

	// 메인 화면용 인기 객실 유형 n개 (유형에 속한 객실들의 예약 수 합계가 많은 순)
	public List<RoomType> selectPopularTypes(Connection conn, int n) throws SQLException {
		List<RoomType> rest = selectTypes(conn, null, null, 1);
		List<RoomType> result = new ArrayList<RoomType>();
		// 남은 유형 중 예약 수가 가장 많은 것을 하나씩 꺼내 n 개를 채운다 (정렬 대신 단순 반복)
		//   예약 수가 같으면 앞쪽(호실 번호가 낮은) 유형이 먼저
		while (result.size() < n && rest.size() > 0) {
			int best = 0;
			for (int i = 1; i < rest.size(); i++) {
				if (rest.get(i).getResCount() > rest.get(best).getResCount()) {
					best = i;
				}
			}
			result.add(rest.remove(best));
		}
		return result;
	}

	// 관리자 객실 목록용 (조건 없이 전부, 등록 순서)
	public List<Room> selectAll(Connection conn) throws SQLException {
		return selectRooms(conn, "select " + COLUMNS + " from room order by roomId", null);
	}

	// 한 유형의 객실 전부 (호실 번호 순서) : 객실 상세의 예약 달력에서 사용
	public List<Room> selectByType(Connection conn, String roomType) throws SQLException {
		return selectRooms(conn, "select " + COLUMNS + " from room where roomType = ?" + ORDER_BY_ROOM_NO, roomType);
	}

	public Room selectById(Connection conn, int roomId) throws SQLException {
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		Room room = null;
		try {
			pstmt = conn.prepareStatement("select " + COLUMNS + " from room where roomId = ?");
			pstmt.setInt(1, roomId);
			rs = pstmt.executeQuery();
			if (rs.next()) {
				room = makeRoom(rs);
			}
		} finally {
			JdbcUtil.close(rs);
			JdbcUtil.close(pstmt);
		}
		if (room != null) {
			List<Room> one = new ArrayList<Room>();
			one.add(room);
			markSingleView(conn, one);
		}
		return room;
	}

	public void insert(Connection conn, Room room) throws SQLException {
		PreparedStatement pstmt = null;
		try {
			pstmt = conn.prepareStatement(
					"insert into room (roomType, roomNo, price, discountRate, capacity, bedCount,"
					+ " amenities, description, photo, photoType, baseGuests, extraPrice, roomSize, viewType)"
					+ " values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)");
			pstmt.setString(1, room.getRoomType());
			pstmt.setString(2, room.getRoomNo());
			pstmt.setInt(3, room.getPrice());
			pstmt.setInt(4, room.getDiscountRate());
			pstmt.setInt(5, room.getCapacity());
			pstmt.setInt(6, room.getBedCount());
			pstmt.setString(7, room.getAmenities());
			pstmt.setString(8, room.getDescription());
			pstmt.setBytes(9, room.getPhotoData());   // 사진 파일 내용(byte 배열)을 그대로 저장
			pstmt.setString(10, room.getPhotoType());
			pstmt.setInt(11, room.getBaseGuests());
			pstmt.setInt(12, room.getExtraPrice());
			pstmt.setInt(13, room.getRoomSize());
			pstmt.setString(14, room.getViewType());
			pstmt.executeUpdate();
		} finally {
			JdbcUtil.close(pstmt);
		}
	}

	// 사진을 뺀 나머지 정보 수정
	public void update(Connection conn, Room room) throws SQLException {
		PreparedStatement pstmt = null;
		try {
			pstmt = conn.prepareStatement(
					"update room set roomType=?, roomNo=?, price=?, discountRate=?, capacity=?, bedCount=?,"
					+ " amenities=?, description=?, baseGuests=?, extraPrice=?, roomSize=?, viewType=? where roomId=?");
			pstmt.setString(1, room.getRoomType());
			pstmt.setString(2, room.getRoomNo());
			pstmt.setInt(3, room.getPrice());
			pstmt.setInt(4, room.getDiscountRate());
			pstmt.setInt(5, room.getCapacity());
			pstmt.setInt(6, room.getBedCount());
			pstmt.setString(7, room.getAmenities());
			pstmt.setString(8, room.getDescription());
			pstmt.setInt(9, room.getBaseGuests());
			pstmt.setInt(10, room.getExtraPrice());
			pstmt.setInt(11, room.getRoomSize());
			pstmt.setString(12, room.getViewType());
			pstmt.setInt(13, room.getRoomId());
			pstmt.executeUpdate();
		} finally {
			JdbcUtil.close(pstmt);
		}
	}

	// 사진만 수정 (새 사진을 올린 경우에만 호출)
	public void updatePhoto(Connection conn, Room room) throws SQLException {
		PreparedStatement pstmt = null;
		try {
			pstmt = conn.prepareStatement("update room set photo=?, photoType=? where roomId=?");
			pstmt.setBytes(1, room.getPhotoData());
			pstmt.setString(2, room.getPhotoType());
			pstmt.setInt(3, room.getRoomId());
			pstmt.executeUpdate();
		} finally {
			JdbcUtil.close(pstmt);
		}
	}

	// ★ 예약 수 +1 / -1 (수업 MovieDao.updateFreq 와 같은 방식) : 인기순 정렬에 사용
	//   예약하면 updateResCount(conn, roomId, 1), 취소하면 updateResCount(conn, roomId, -1)
	public void updateResCount(Connection conn, int roomId, int change) throws SQLException {
		PreparedStatement pstmt = null;
		try {
			pstmt = conn.prepareStatement("update room set resCount = resCount + ? where roomId = ?");
			pstmt.setInt(1, change);
			pstmt.setInt(2, roomId);
			pstmt.executeUpdate();
		} finally {
			JdbcUtil.close(pstmt);
		}
	}

	// ★ 리뷰 평점 반영 : 새 평균 = (기존 평균 x 기존 개수 + 새 평점) / (기존 개수 + 1)
	public void addRating(Connection conn, int roomId, int rating) throws SQLException {
		Room room = selectById(conn, roomId);
		int count = room.getReviewCount() + 1;
		double avg = (room.getAvgRating() * room.getReviewCount() + rating) / count;
		updateRating(conn, roomId, avg, count);
	}

	// 리뷰 삭제 시 평점 빼기 : 새 평균 = (기존 평균 x 기존 개수 - 지운 평점) / (기존 개수 - 1)
	public void removeRating(Connection conn, int roomId, int rating) throws SQLException {
		Room room = selectById(conn, roomId);
		int count = room.getReviewCount() - 1;
		double avg = 0;
		if (count > 0) {
			avg = (room.getAvgRating() * room.getReviewCount() - rating) / count;
		}
		updateRating(conn, roomId, avg, count);
	}

	private void updateRating(Connection conn, int roomId, double avgRating, int reviewCount) throws SQLException {
		PreparedStatement pstmt = null;
		try {
			pstmt = conn.prepareStatement("update room set avgRating = ?, reviewCount = ? where roomId = ?");
			pstmt.setDouble(1, avgRating);
			pstmt.setInt(2, reviewCount);
			pstmt.setInt(3, roomId);
			pstmt.executeUpdate();
		} finally {
			JdbcUtil.close(pstmt);
		}
	}

	// 객실 사진만 가져오기 (room/photo.jsp 에서 사용). 사진이 없으면 null
	public Room selectPhoto(Connection conn, int roomId) throws SQLException {
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		Room room = null;
		try {
			pstmt = conn.prepareStatement("select photo, photoType from room where roomId = ? and photo is not null");
			pstmt.setInt(1, roomId);
			rs = pstmt.executeQuery();
			if (rs.next()) {
				room = new Room();
				room.setPhotoData(rs.getBytes("photo"));
				room.setPhotoType(rs.getString("photoType"));
			}
		} finally {
			JdbcUtil.close(rs);
			JdbcUtil.close(pstmt);
		}
		return room;
	}

	public void deleteById(Connection conn, int roomId) throws SQLException {
		PreparedStatement pstmt = null;
		try {
			pstmt = conn.prepareStatement("delete from room where roomId = ?");
			pstmt.setInt(1, roomId);
			pstmt.executeUpdate();
		} finally {
			JdbcUtil.close(pstmt);
		}
	}
}
