package my.ai;

import java.io.IOException;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.time.Duration;

import com.google.gson.JsonObject;
import com.google.gson.JsonParser;

// 수업 OllamaClient 그대로
public class OllamaClient {

	private static final String API_URL = "http://localhost:11435/api/generate";   // 학교 서버 포트
	private static final String MODEL = "gemma3:12b";

	private final HttpClient client = HttpClient.newBuilder()
			.connectTimeout(Duration.ofSeconds(10))
			.build();

	// 프롬프트 보내고 답변 글자만 돌려줌
	public String ask(String prompt) throws IOException, InterruptedException {
		JsonObject body = new JsonObject();
		body.addProperty("model", MODEL);
		body.addProperty("prompt", prompt);
		body.addProperty("stream", false);   // 한 번에 다 받기

		HttpRequest request = HttpRequest.newBuilder()
				.uri(URI.create(API_URL))
				.timeout(Duration.ofSeconds(180))   // 답변이 길면 오래 걸려서 넉넉하게
				.header("Content-Type", "application/json")
				.POST(HttpRequest.BodyPublishers.ofString(body.toString(), StandardCharsets.UTF_8))
				.build();

		HttpResponse<String> response = client.send(request,
				HttpResponse.BodyHandlers.ofString(StandardCharsets.UTF_8));

		if (response.statusCode() != 200) {
			throw new IOException("Ollama 오류: HTTP " + response.statusCode());
		}

		JsonObject result = JsonParser.parseString(response.body()).getAsJsonObject();
		if (!result.has("response") || result.get("response").isJsonNull()) {
			throw new IOException("Ollama 응답에 답변이 없습니다.");
		}
		return result.get("response").getAsString();
	}
}
