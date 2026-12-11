package my.dao;

import java.sql.*;
import java.util.ArrayList;
import java.util.List;

import my.model.Review;
import my.util.JdbcUtil;

// 리뷰
public class ReviewDao {

	private Review makeReview(ResultSet rs) throws SQLException {
		Review review = new Review();
		review.setReviewId(rs.getInt("reviewId"));
		review.setResId(rs.getInt("resId"));
		review.setUserId(rs.getString("userId"));
		review.setRoomId(rs.getInt("roomId"));
		review.setRoomType(rs.getString("roomType"));
		review.setRating(rs.getInt("rating"));
		review.setContent(rs.getString("content"));
		review.setRegDate(rs.getTimestamp("regDate"));
		return review;
	}

	public void insert(Connection conn, Review review) throws SQLException {
		PreparedStatement pstmt = null;
		try {
			pstmt = conn.prepareStatement(
					"insert into review (resId, userId, roomId, roomType, rating, content, regDate)"
					+ " values (?, ?, ?, ?, ?, ?, now())");
			pstmt.setInt(1, review.getResId());
			pstmt.setString(2, review.getUserId());
			pstmt.setInt(3, review.getRoomId());
			pstmt.setString(4, review.getRoomType());
			pstmt.setInt(5, review.getRating());
			pstmt.setString(6, review.getContent());
			pstmt.executeUpdate();
		} finally {
			JdbcUtil.close(pstmt);
		}
	}

	public Review selectById(Connection conn, int reviewId) throws SQLException {
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		Review review = null;
		try {
			pstmt = conn.prepareStatement("select * from review where reviewId = ?");
			pstmt.setInt(1, reviewId);
			rs = pstmt.executeQuery();
			if (rs.next()) {
				review = makeReview(rs);
			}
		} finally {
			JdbcUtil.close(rs);
			JdbcUtil.close(pstmt);
		}
		return review;
	}

	// column 은 밑에 메서드에서 정해진 값만 넘어옴
	private List<Review> selectList(Connection conn, String column, String value) throws SQLException {
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		List<Review> list = new ArrayList<Review>();
		try {
			if (column == null) {   // 관리자 전체 목록
				pstmt = conn.prepareStatement("select * from review order by regDate desc");
			} else {
				pstmt = conn.prepareStatement("select * from review where " + column + " = ? order by regDate desc");
				pstmt.setString(1, value);
			}
			rs = pstmt.executeQuery();
			while (rs.next()) {
				list.add(makeReview(rs));
			}
		} finally {
			JdbcUtil.close(rs);
			JdbcUtil.close(pstmt);
		}
		return list;
	}

	// 객실 상세 화면
	public List<Review> selectByRoomType(Connection conn, String roomType) throws SQLException {
		return selectList(conn, "roomType", roomType);
	}

	// 마이페이지 내 리뷰
	public List<Review> selectByUser(Connection conn, String userId) throws SQLException {
		return selectList(conn, "userId", userId);
	}

	public List<Review> selectAll(Connection conn) throws SQLException {
		return selectList(conn, null, null);
	}

	public void deleteById(Connection conn, int reviewId) throws SQLException {
		PreparedStatement pstmt = null;
		try {
			pstmt = conn.prepareStatement("delete from review where reviewId = ?");
			pstmt.setInt(1, reviewId);
			pstmt.executeUpdate();
		} finally {
			JdbcUtil.close(pstmt);
		}
	}
}
