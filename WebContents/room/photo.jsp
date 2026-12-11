<%@ page language="java" pageEncoding="UTF-8" trimDirectiveWhitespaces="true"%>
<%@ page import="java.io.File,java.sql.*,my.util.*,my.dao.*,my.model.*" %>

<%-- <img src="photo.jsp?roomId=3"> 처럼 써서 DB 에 있는 사진을 내보냄 --%>
<%
	int roomId = Integer.parseInt(request.getParameter("roomId"));

	Connection conn = ConnectionProvider.getConnection();
	Room photo = null;
	Room room = null;
	try {
		RoomDao dao = new RoomDao();
		photo = dao.selectPhoto(conn, roomId);
		if (photo == null) {
			room = dao.selectById(conn, roomId);
		}
	} finally {
		JdbcUtil.close(conn);
	}

	// 올린 사진 없으면 유형/전망별 기본 그림으로
	if (photo == null) {
		String image = "/images/noimage.svg";
		if (room != null && room.getTypeImage() != null) {
			String[] views = { room.getViewImage(), "ocean", "city", "park" };
			for (int i = 0; i < views.length; i++) {
				String path = "/images/rooms/" + room.getTypeImage() + "-" + views[i] + ".png";
				if (new File(application.getRealPath(path)).exists()) {
					image = path;
					break;
				}
			}
		}
		response.sendRedirect(request.getContextPath() + image);
		return;
	}

	// 글자 말고 바이트로 보내야 해서 JSP 출력 버퍼 비우고 시작
	out.clear();
	out = pageContext.pushBody();
	response.setContentType(photo.getPhotoType());
	response.setHeader("Cache-Control", "no-cache");
	response.getOutputStream().write(photo.getPhotoData());
%>
