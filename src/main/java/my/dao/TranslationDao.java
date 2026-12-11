package my.dao;

import java.sql.*;

import my.util.JdbcUtil;

// 번역 캐시 : 한 번 번역한 문장은 DB 에서 바로 꺼냄
public class TranslationDao {

	public String selectEn(Connection conn, String ko) throws SQLException {
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		try {
			pstmt = conn.prepareStatement("select en from translation where ko = ?");
			pstmt.setString(1, ko);
			rs = pstmt.executeQuery();
			if (rs.next()) {
				return rs.getString("en");
			}
			return null;   // 없으면 새로 번역해야 함
		} finally {
			JdbcUtil.close(rs);
			JdbcUtil.close(pstmt);
		}
	}

	public void insert(Connection conn, String ko, String en) throws SQLException {
		PreparedStatement pstmt = null;
		try {
			pstmt = conn.prepareStatement("replace into translation (ko, en) values (?, ?)");   // 이미 있으면 덮어씀
			pstmt.setString(1, ko);
			pstmt.setString(2, en);
			pstmt.executeUpdate();
		} finally {
			JdbcUtil.close(pstmt);
		}
	}
}
