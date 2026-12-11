package my.dao;

import java.sql.*;
import java.util.ArrayList;
import java.util.List;

import my.model.PayCard;
import my.util.JdbcUtil;

// 간편결제 카드 (끝 4자리만 저장)
public class PayCardDao {

	public List<PayCard> selectByUser(Connection conn, String userId) throws SQLException {
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		List<PayCard> list = new ArrayList<PayCard>();
		try {
			pstmt = conn.prepareStatement("select * from pay_card where userId = ? order by isDefault desc, cardId");   // 기본 카드가 맨 위
			pstmt.setString(1, userId);
			rs = pstmt.executeQuery();
			while (rs.next()) {
				PayCard card = new PayCard();
				card.setCardId(rs.getInt("cardId"));
				card.setUserId(rs.getString("userId"));
				card.setCardCompany(rs.getString("cardCompany"));
				card.setCardName(rs.getString("cardName"));
				card.setLast4(rs.getString("last4"));
				card.setDefaultCard(rs.getInt("isDefault") == 1);
				list.add(card);
			}
		} finally {
			JdbcUtil.close(rs);
			JdbcUtil.close(pstmt);
		}
		return list;
	}

	// 남의 카드 번호로 결제 못 하게 내 카드 중에서만 찾음
	public PayCard selectMine(Connection conn, int cardId, String userId) throws SQLException {
		for (PayCard card : selectByUser(conn, userId)) {
			if (card.getCardId() == cardId) {
				return card;
			}
		}
		return null;
	}

	public void insert(Connection conn, PayCard card) throws SQLException {
		PreparedStatement pstmt = null;
		try {
			pstmt = conn.prepareStatement("insert into pay_card (userId, cardCompany, cardName, last4, isDefault) values (?, ?, ?, ?, ?)");
			pstmt.setString(1, card.getUserId());
			pstmt.setString(2, card.getCardCompany());
			pstmt.setString(3, card.getCardName());
			pstmt.setString(4, card.getLast4());
			pstmt.setInt(5, card.isDefaultCard() ? 1 : 0);
			pstmt.executeUpdate();
		} finally {
			JdbcUtil.close(pstmt);
		}
	}

	// 고른 카드만 1, 나머지는 0
	public void updateDefault(Connection conn, int cardId, String userId) throws SQLException {
		PreparedStatement pstmt = null;
		try {
			pstmt = conn.prepareStatement("update pay_card set isDefault = if(cardId = ?, 1, 0) where userId = ?");
			pstmt.setInt(1, cardId);
			pstmt.setString(2, userId);
			pstmt.executeUpdate();
		} finally {
			JdbcUtil.close(pstmt);
		}
	}

	public void delete(Connection conn, int cardId, String userId) throws SQLException {
		PreparedStatement pstmt = null;
		try {
			pstmt = conn.prepareStatement("delete from pay_card where cardId = ? and userId = ?");
			pstmt.setInt(1, cardId);
			pstmt.setString(2, userId);
			pstmt.executeUpdate();
		} finally {
			JdbcUtil.close(pstmt);
		}
	}

	public void deleteByUser(Connection conn, String userId) throws SQLException {
		PreparedStatement pstmt = null;
		try {
			pstmt = conn.prepareStatement("delete from pay_card where userId = ?");
			pstmt.setString(1, userId);
			pstmt.executeUpdate();
		} finally {
			JdbcUtil.close(pstmt);
		}
	}
}
