package my.model;

// 챗봇 대화 한 줄 (세션에 저장해서 Serializable)
public class ChatMessage implements java.io.Serializable {
	private String role;   // user / bot / error
	private String text;

	public ChatMessage(String role, String text) {
		this.role = role;
		this.text = text;
	}

	public String getRole() {
		return role;
	}
	public String getText() {
		return text;
	}
	public boolean isUser() {
		return role.equals("user");
	}
	public boolean isError() {
		return role.equals("error");
	}
}
