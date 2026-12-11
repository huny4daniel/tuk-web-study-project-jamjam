package my.util;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.SQLException;

// 수업 파일 그대로 씀
public class ConnectionProvider {

	public static Connection getConnection() throws SQLException {
		return DriverManager.getConnection("jdbc:apache:commons:dbcp:/pool");   // pool.jocl 에 설정한 풀에서 꺼냄
	}
}
