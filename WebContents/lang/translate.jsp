<%@ page language="java" contentType="application/json; charset=UTF-8" pageEncoding="UTF-8" trimDirectiveWhitespaces="true"%>
<%@ page import="java.sql.*,java.util.*,my.util.*,my.dao.*,my.ai.*,com.google.gson.JsonArray" %>
<%-- 화면의 한글들을 받아서 영어로 돌려줌 (inc/translate.jsp 가 fetch 로 부름) --%>
<%
	request.setCharacterEncoding("utf-8");
	String[] koArr = request.getParameterValues("t");
	if (koArr == null) {
		koArr = new String[0];
	}

	String[] enArr = new String[koArr.length];
	List<String> missKo = new ArrayList<String>();
	List<Integer> missIndex = new ArrayList<Integer>();

	Connection conn = ConnectionProvider.getConnection();
	try {
		TranslationDao dao = new TranslationDao();
		for (int i = 0; i < koArr.length && i < 60; i++) {   // 한 번에 60개까지만
			String ko = koArr[i];
			enArr[i] = ko;
			if (ko == null || ko.length() > 700) {
				continue;
			}
			// 번역해 둔 거 있으면 바로 씀
			String cached = dao.selectEn(conn, ko);
			if (cached != null) {
				enArr[i] = cached;
			} else if (!missKo.contains(ko)) {   // 없는 것만 모아서 한 번에 번역
				missKo.add(ko);
				missIndex.add(i);
			}
		}

		if (missKo.size() > 0) {
			try {
				List<String> translated = new Translator().translate(missKo);   // Ollama
				for (int k = 0; k < missKo.size(); k++) {
					dao.insert(conn, missKo.get(k), translated.get(k));   // 다음부터는 DB 에서 꺼내 씀
				}
				for (int i = 0; i < koArr.length && i < 60; i++) {
					String cached = dao.selectEn(conn, koArr[i]);
					if (cached != null) {
						enArr[i] = cached;
					}
				}
			} catch (Exception e) {
				application.log("영어 번역 실패 (Ollama 연결 확인) : " + e.getMessage());   // AI 서버 꺼져 있으면 그냥 한글로 둠
			}
		}
	} finally {
		JdbcUtil.close(conn);
	}

	JsonArray result = new JsonArray();
	for (int i = 0; i < enArr.length; i++) {
		result.add(enArr[i] == null ? "" : enArr[i]);
	}
	out.print(result.toString());
%>
