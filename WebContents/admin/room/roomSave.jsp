<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="com.oreilly.servlet.*,com.oreilly.servlet.multipart.*" %>
<%@ page import="java.io.*,java.nio.file.Files,java.sql.*,my.util.*,my.dao.*,my.model.*" %>
<%@ include file="/inc/adminCheck.jsp" %>
<%
	// 사진은 임시 폴더에 받았다가 바로 DB 로 옮김 (수업 movieupload.jsp 방식)
	File tempDir = (File) application.getAttribute("javax.servlet.context.tempdir");
	MultipartRequest multi = new MultipartRequest(request, tempDir.getAbsolutePath(), 10 * 1024 * 1024, "utf-8",   // 10MB 까지
			new DefaultFileRenamePolicy());

	Room room = new Room();
	room.setRoomId(Integer.parseInt(multi.getParameter("roomId")));
	room.setRoomType(multi.getParameter("roomType"));
	room.setRoomNo(multi.getParameter("roomNo"));
	room.setRoomSize(Integer.parseInt(multi.getParameter("roomSize")));
	room.setPrice(Integer.parseInt(multi.getParameter("price")));
	room.setDiscountRate(Integer.parseInt(multi.getParameter("discountRate")));
	room.setCapacity(Integer.parseInt(multi.getParameter("capacity")));
	room.setBaseGuests(Integer.parseInt(multi.getParameter("baseGuests")));
	room.setExtraPrice(Integer.parseInt(multi.getParameter("extraPrice")));
	room.setBedCount(Integer.parseInt(multi.getParameter("bedCount")));
	room.setViewType(multi.getParameter("viewType"));
	room.setAmenities(multi.getParameter("amenities"));
	room.setDescription(multi.getParameter("description"));

	// 사진 올렸으면 바이트로 읽어서 넣고 임시 파일은 지움
	File photoFile = multi.getFile("photo");
	if (photoFile != null) {
		room.setPhotoData(Files.readAllBytes(photoFile.toPath()));
		room.setPhotoType(multi.getContentType("photo"));
		photoFile.delete();
	}

	Connection conn = ConnectionProvider.getConnection();
	try {
		RoomDao dao = new RoomDao();
		if (room.getRoomId() == 0) {   // roomId 0 이면 새 객실
			dao.insert(conn, room);
		} else {
			dao.update(conn, room);
			if (room.getPhotoData() != null) {
				dao.updatePhoto(conn, room);
			} else if (multi.getParameter("photoReset") != null) {   // 기본 그림으로 되돌리기 (photo = null)
				dao.updatePhoto(conn, room);
			}
		}
	} finally {
		JdbcUtil.close(conn);
	}
%>
<script>
	alert("저장되었습니다.");
	location.href = "roomList.jsp";
</script>
