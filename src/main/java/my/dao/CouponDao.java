package my.dao;

import java.sql.*;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;

import my.model.Coupon;
import my.util.JdbcUtil;

// 쿠폰 원본 (coupon 테이블)
public class CouponDao {

	// rs 한 줄 → Coupon
	private Coupon makeCoupon(ResultSet rs) throws SQLException {
		Coupon coupon = new Coupon();
		coupon.setCouponCode(rs.getString("couponCode"));
		coupon.setCouponName(rs.getString("couponName"));
		coupon.setDiscountRate(rs.getInt("discountRate"));
		coupon.setStartDate(rs.getString("startDate"));
		coupon.setEndDate(rs.getString("endDate"));
		coupon.setIssueType(rs.getString("issueType"));
		return coupon;
	}

	// 관리자 쿠폰 목록
	public List<Coupon> selectAll(Connection conn) throws SQLException {
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		List<Coupon> list = new ArrayList<Coupon>();
		try {
			pstmt = conn.prepareStatement("select * from coupon order by endDate desc");
			rs = pstmt.executeQuery();
			while (rs.next()) {
				list.add(makeCoupon(rs));
			}
		} finally {
			JdbcUtil.close(rs);
			JdbcUtil.close(pstmt);
		}
		return list;
	}

	// 발급 방식별로 기간 안 끝난 쿠폰만 (가입축하 / 다운로드)
	public List<Coupon> selectByIssueType(Connection conn, String issueType) throws SQLException {
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		List<Coupon> list = new ArrayList<Coupon>();
		try {
			pstmt = conn.prepareStatement("select * from coupon where issueType = ? and endDate >= ? order by endDate");
			pstmt.setString(1, issueType);
			pstmt.setString(2, LocalDate.now().toString());   // 오늘 날짜
			rs = pstmt.executeQuery();
			while (rs.next()) {
				list.add(makeCoupon(rs));
			}
		} finally {
			JdbcUtil.close(rs);
			JdbcUtil.close(pstmt);
		}
		return list;
	}

	public void insert(Connection conn, Coupon coupon) throws SQLException {
		PreparedStatement pstmt = null;
		try {
			pstmt = conn.prepareStatement(
					"insert into coupon (couponCode, couponName, discountRate, startDate, endDate, issueType) values (?, ?, ?, ?, ?, ?)");
			pstmt.setString(1, coupon.getCouponCode());
			pstmt.setString(2, coupon.getCouponName());
			pstmt.setInt(3, coupon.getDiscountRate());
			pstmt.setString(4, coupon.getStartDate());
			pstmt.setString(5, coupon.getEndDate());
			pstmt.setString(6, coupon.getIssueType());
			pstmt.executeUpdate();
		} finally {
			JdbcUtil.close(pstmt);
		}
	}

	// 회원 쿠폰함에 복사된 건 그대로 남음
	public void deleteByCode(Connection conn, String couponCode) throws SQLException {
		PreparedStatement pstmt = null;
		try {
			pstmt = conn.prepareStatement("delete from coupon where couponCode = ?");
			pstmt.setString(1, couponCode);
			pstmt.executeUpdate();
		} finally {
			JdbcUtil.close(pstmt);
		}
	}
}
