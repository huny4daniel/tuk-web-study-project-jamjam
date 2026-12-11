package my.dao;

import java.sql.*;
import java.util.ArrayList;
import java.util.List;

import my.model.Member;
import my.util.JdbcUtil;

// 회원
public class MemberDao {

	public void insert(Connection conn, Member member) throws SQLException {
		PreparedStatement pstmt = null;
		try {
			pstmt = conn.prepareStatement(
					"insert into member (userId, password, name, phone, email, registerTime)"
					+ " values (?, ?, ?, ?, ?, now())");   // 가입 시각은 DB 시간으로
			pstmt.setString(1, member.getUserId());
			pstmt.setString(2, member.getPassword());
			pstmt.setString(3, member.getName());
			pstmt.setString(4, member.getPhone());
			pstmt.setString(5, member.getEmail());
			pstmt.executeUpdate();
		} finally {
			JdbcUtil.close(pstmt);
		}
	}

	// 아이디 중복확인 (있으면 true)
	public boolean idCheck(Connection conn, String userId) throws SQLException {
		return selectById(conn, userId) != null;
	}

	public Member selectById(Connection conn, String userId) throws SQLException {
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		Member member = null;
		try {
			pstmt = conn.prepareStatement("select * from member where userId = ?");
			pstmt.setString(1, userId);
			rs = pstmt.executeQuery();
			if (rs.next()) {
				member = new Member();
				member.setUserId(rs.getString("userId"));
				member.setPassword(rs.getString("password"));
				member.setName(rs.getString("name"));
				member.setPhone(rs.getString("phone"));
				member.setEmail(rs.getString("email"));
				member.setRegisterTime(rs.getTimestamp("registerTime"));
			}
		} finally {
			JdbcUtil.close(rs);
			JdbcUtil.close(pstmt);
		}
		return member;
	}

	// 아이디 비번 맞으면 회원 정보, 틀리면 null
	public Member login(Connection conn, String userId, String password) throws SQLException {
		Member member = selectById(conn, userId);
		if (member != null && member.getPassword().equals(password)) {
			return member;
		}
		return null;
	}

	// 관리자 회원 목록 (비번은 안 읽음)
	public List<Member> selectAll(Connection conn) throws SQLException {
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		List<Member> list = new ArrayList<Member>();
		try {
			pstmt = conn.prepareStatement("select * from member order by registerTime desc");
			rs = pstmt.executeQuery();
			while (rs.next()) {
				Member member = new Member();
				member.setUserId(rs.getString("userId"));
				member.setName(rs.getString("name"));
				member.setPhone(rs.getString("phone"));
				member.setEmail(rs.getString("email"));
				member.setRegisterTime(rs.getTimestamp("registerTime"));
				list.add(member);
			}
		} finally {
			JdbcUtil.close(rs);
			JdbcUtil.close(pstmt);
		}
		return list;
	}

	public void delete(Connection conn, String userId) throws SQLException {
		PreparedStatement pstmt = null;
		try {
			pstmt = conn.prepareStatement("delete from member where userId = ?");
			pstmt.setString(1, userId);
			pstmt.executeUpdate();
		} finally {
			JdbcUtil.close(pstmt);
		}
	}

	public void update(Connection conn, Member member) throws SQLException {
		PreparedStatement pstmt = null;
		try {
			pstmt = conn.prepareStatement(
					"update member set password=?, name=?, phone=?, email=? where userId=?");
			pstmt.setString(1, member.getPassword());
			pstmt.setString(2, member.getName());
			pstmt.setString(3, member.getPhone());
			pstmt.setString(4, member.getEmail());
			pstmt.setString(5, member.getUserId());
			pstmt.executeUpdate();
		} finally {
			JdbcUtil.close(pstmt);
		}
	}
}
