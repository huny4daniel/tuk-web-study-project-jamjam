package my.dao;

import java.sql.*;
import java.util.ArrayList;
import java.util.List;

import my.model.Coupon;
import my.model.MemberCoupon;
import my.util.JdbcUtil;

// 회원 쿠폰함 (받을 때 쿠폰 정보를 복사해둠)
public class MemberCouponDao {

	private MemberCoupon makeMemberCoupon(ResultSet rs) throws SQLException {
		MemberCoupon mc = new MemberCoupon();
		mc.setMcId(rs.getInt("mcId"));
		mc.setUserId(rs.getString("userId"));
		mc.setCouponCode(rs.getString("couponCode"));
		mc.setCouponName(rs.getString("couponName"));
		mc.setDiscountRate(rs.getInt("discountRate"));
		mc.setStartDate(rs.getString("startDate"));
		mc.setEndDate(rs.getString("endDate"));
		mc.setUsed(rs.getInt("used") == 1);
		mc.setUsedResId(rs.getInt("usedResId"));
		mc.setIssueDate(rs.getTimestamp("issueDate"));
		return mc;
	}

	private List<MemberCoupon> selectList(Connection conn, String sql, String param) throws SQLException {
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		List<MemberCoupon> list = new ArrayList<MemberCoupon>();
		try {
			pstmt = conn.prepareStatement(sql);
			pstmt.setString(1, param);
			rs = pstmt.executeQuery();
			while (rs.next()) {
				list.add(makeMemberCoupon(rs));
			}
		} finally {
			JdbcUtil.close(rs);
			JdbcUtil.close(pstmt);
		}
		return list;
	}

	// 쿠폰함 화면 : 사용 가능 → 기간 전 → 만료 → 사용 완료 순서
	public List<MemberCoupon> selectByUser(Connection conn, String userId) throws SQLException {
		List<MemberCoupon> all = selectList(conn, "select * from member_coupon where userId = ? order by endDate", userId);
		List<MemberCoupon> result = new ArrayList<MemberCoupon>();
		for (int step = 1; step <= 4; step++) {   // 4번 돌면서 순서대로 담기
			for (MemberCoupon mc : all) {
				if ((step == 1 && mc.isUsable())
						|| (step == 2 && !mc.isUsed() && mc.isNotStarted())
						|| (step == 3 && !mc.isUsed() && mc.isExpired())
						|| (step == 4 && mc.isUsed())) {
					result.add(mc);
				}
			}
		}
		return result;
	}

	// 결제 화면에서 고를 수 있는 쿠폰 (할인 큰 순)
	public List<MemberCoupon> selectUsable(Connection conn, String userId) throws SQLException {
		List<MemberCoupon> result = new ArrayList<MemberCoupon>();
		for (MemberCoupon mc : selectList(conn, "select * from member_coupon where userId = ? and used = 0 order by discountRate desc", userId)) {
			if (mc.isUsable()) {
				result.add(mc);
			}
		}
		return result;
	}

	public MemberCoupon selectById(Connection conn, int mcId) throws SQLException {
		List<MemberCoupon> list = selectList(conn, "select * from member_coupon where mcId = ?", String.valueOf(mcId));
		return list.size() == 0 ? null : list.get(0);
	}

	// 같은 쿠폰 두 장 못 받게
	public boolean hasCoupon(Connection conn, String userId, String couponCode) throws SQLException {
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		try {
			pstmt = conn.prepareStatement("select mcId from member_coupon where userId = ? and couponCode = ?");
			pstmt.setString(1, userId);
			pstmt.setString(2, couponCode);
			rs = pstmt.executeQuery();
			return rs.next();
		} finally {
			JdbcUtil.close(rs);
			JdbcUtil.close(pstmt);
		}
	}

	// 쿠폰 지급. 이미 있으면 false
	public boolean issue(Connection conn, String userId, Coupon coupon) throws SQLException {
		if (hasCoupon(conn, userId, coupon.getCouponCode())) {
			return false;
		}
		PreparedStatement pstmt = null;
		try {
			pstmt = conn.prepareStatement(
					"insert into member_coupon (userId, couponCode, couponName, discountRate, startDate, endDate, used, issueDate)"
					+ " values (?, ?, ?, ?, ?, ?, 0, now())");
			pstmt.setString(1, userId);
			pstmt.setString(2, coupon.getCouponCode());
			pstmt.setString(3, coupon.getCouponName());
			pstmt.setInt(4, coupon.getDiscountRate());
			pstmt.setString(5, coupon.getStartDate());
			pstmt.setString(6, coupon.getEndDate());
			pstmt.executeUpdate();
			return true;
		} finally {
			JdbcUtil.close(pstmt);
		}
	}

	// 예약할 때 사용 처리 (어느 예약에 썼는지도 저장)
	public void markUsed(Connection conn, int mcId, int resId) throws SQLException {
		PreparedStatement pstmt = null;
		try {
			pstmt = conn.prepareStatement("update member_coupon set used = 1, usedResId = ? where mcId = ?");
			pstmt.setInt(1, resId);
			pstmt.setInt(2, mcId);
			pstmt.executeUpdate();
		} finally {
			JdbcUtil.close(pstmt);
		}
	}

	// 예약 취소하면 쿠폰 다시 돌려줌
	public void restoreByRes(Connection conn, int resId) throws SQLException {
		PreparedStatement pstmt = null;
		try {
			pstmt = conn.prepareStatement("update member_coupon set used = 0, usedResId = 0 where usedResId = ?");
			pstmt.setInt(1, resId);
			pstmt.executeUpdate();
		} finally {
			JdbcUtil.close(pstmt);
		}
	}

	// 관리자 쿠폰 목록에 "지급 n명"
	public int countByCode(Connection conn, String couponCode) throws SQLException {
		return selectList(conn, "select * from member_coupon where couponCode = ?", couponCode).size();
	}
}
