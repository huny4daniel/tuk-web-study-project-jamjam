package my.util;

import javax.servlet.http.HttpServlet;
import javax.servlet.ServletConfig;
import javax.servlet.ServletException;
import java.util.StringTokenizer;

// 서버 켜질 때 DBCP 드라이버 등록 (web.xml 에 설정, 수업 파일)
public class DBCPInit extends HttpServlet {

	public void init(ServletConfig config) throws ServletException {
		try {
			// web.xml 에 적어둔 jdbc 드라이버들 로딩
			String drivers = config.getInitParameter("jdbcdriver");
			StringTokenizer st = new StringTokenizer(drivers, ",");
			while (st.hasMoreTokens()) {
				String jdbcDriver = st.nextToken();
				Class.forName(jdbcDriver);
			}

			Class.forName("org.apache.commons.dbcp.PoolingDriver");
		} catch(Exception ex) {
			throw new ServletException(ex);
		}
	}
}
