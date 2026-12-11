package my.dao;

import java.sql.*;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;

import my.model.Room;
import my.model.RoomType;
import my.util.JdbcUtil;

// 객실
public class RoomDao {

	// photo 는 무거워서 목록 읽을 땐 뺌
	private static final String COLUMNS =
			"roomId, roomType, roomNo, roomSize, price, discountRate, capacity, baseGuests, extraPrice, bedCount,"
			+ " viewType, amenities, description, avgRating, reviewCount, resCount";

	// 글자 순이면 1001호가 201호보다 앞이라 길이 먼저 정렬
	private static final String ORDER_BY_ROOM_NO = " order by length(roomNo), roomNo";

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

	// 목록 읽는 공통 부분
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
		markSingleView(conn, list);   // 전망 하나뿐인 유형인지 표시
		return list;
	}

	// 유형마다 전망이 몇 종류인지 세서 하나면 singleView = true
	private void markSingleView(Connection conn, List<Room> rooms) throws SQLException {
		HashMap<String, ArrayList<String>> views = new HashMap<String, ArrayList<String>>();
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
					list.add(view);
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

	// 그 기간에 예약 잡혀 있는 방 번호들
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

	// 객실 목록 화면 : 유형별로 묶고 남은 방 세기
	public List<RoomType> selectTypes(Connection conn, String checkIn, String checkOut, int guests) throws SQLException {
		List<Integer> booked = selectBookedRoomIds(conn, checkIn, checkOut);
		LinkedHashMap<String, RoomType> map = new LinkedHashMap<String, RoomType>();
		// 호실 순서대로 넣어야 제일 낮은 호실이 배정됨
		for (Room room : selectRooms(conn, "select " + COLUMNS + " from room" + ORDER_BY_ROOM_NO, null)) {
			if (room.getCapacity() < guests) {   // 인원 안 되는 방 빼기
				continue;
			}
			RoomType type = map.get(room.getRoomType());
			if (type == null) {
				type = new RoomType();
				map.put(room.getRoomType(), type);
			}
			type.add(room, !booked.contains(room.getRoomId()));   // 비었는지 같이 넘김
		}
		return new ArrayList<RoomType>(map.values());
	}

	// 결제 화면에서 유형 하나만 필요할 때
	public RoomType selectType(Connection conn, String roomType, String checkIn, String checkOut, int guests) throws SQLException {
		for (RoomType type : selectTypes(conn, checkIn, checkOut, guests)) {
			if (type.getRoomType().equals(roomType)) {
				return type;
			}
		}
		return null;
	}

	// 메인 인기 객실 (예약 많은 순 n개)
	public List<RoomType> selectPopularTypes(Connection conn, int n) throws SQLException {
		List<RoomType> rest = selectTypes(conn, null, null, 1);
		List<RoomType> result = new ArrayList<RoomType>();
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

	// AI 상담 챗봇에서 씀
	public List<Room> selectAll(Connection conn) throws SQLException {
		return selectRooms(conn, "select " + COLUMNS + " from room order by roomId", null);
	}

	// 페이징용 전체 개수
	public int selectCount(Connection conn) throws SQLException {
		Statement stmt = null;
		ResultSet rs = null;
		try {
			stmt = conn.createStatement();
			rs = stmt.executeQuery("select count(*) from room");
			rs.next();
			return rs.getInt(1);
		} finally {
			JdbcUtil.close(rs);
			JdbcUtil.close(stmt);
		}
	}

	// 관리자 객실 목록 한 페이지
	public List<Room> selectPage(Connection conn, int firstRow, int count) throws SQLException {
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		List<Room> list = new ArrayList<Room>();
		try {
			pstmt = conn.prepareStatement("select " + COLUMNS + " from room order by roomId limit ?, ?");
			pstmt.setInt(1, firstRow);
			pstmt.setInt(2, count);
			rs = pstmt.executeQuery();
			while (rs.next()) {
				list.add(makeRoom(rs));
			}
		} finally {
			JdbcUtil.close(rs);
			JdbcUtil.close(pstmt);
		}
		return list;
	}

	// 방 먼저 달력용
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
			pstmt.setBytes(9, room.getPhotoData());   // 사진 파일 내용 그대로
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

	// 사진은 따로 바꿈 (updatePhoto)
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

	// 수정할 때 새 사진 올렸으면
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

	// 예약 +1 / 취소 -1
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

	// 리뷰 쓰면 평균 다시 계산
	public void addRating(Connection conn, int roomId, int rating) throws SQLException {
		Room room = selectById(conn, roomId);
		int count = room.getReviewCount() + 1;
		double avg = (room.getAvgRating() * room.getReviewCount() + rating) / count;   // (평균 × 개수 + 새 점수) / 새 개수
		updateRating(conn, roomId, avg, count);
	}

	// 관리자가 리뷰 지우면 반대로 빼기
	public void removeRating(Connection conn, int roomId, int rating) throws SQLException {
		Room room = selectById(conn, roomId);
		int count = room.getReviewCount() - 1;
		double avg = 0;
		if (count > 0) {   // 0개 되면 평균 0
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

	// 사진만 (photo.jsp 에서 씀)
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
