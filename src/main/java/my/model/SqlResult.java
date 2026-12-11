package my.model;

import java.util.ArrayList;
import java.util.List;

// 관리자 AI 실행 결과 (select 면 표, 아니면 바뀐 행 수)
public class SqlResult implements java.io.Serializable {
	private String sql;
	private boolean select;
	private List<String> columns = new ArrayList<String>();   // 컬럼 이름
	private List<List<String>> rows = new ArrayList<List<String>>();   // 행마다 값들
	private int updateCount;
	private String message;

	public String getSql() {
		return sql;
	}
	public void setSql(String sql) {
		this.sql = sql;
	}
	public boolean isSelect() {
		return select;
	}
	public void setSelect(boolean select) {
		this.select = select;
	}
	public List<String> getColumns() {
		return columns;
	}
	public List<List<String>> getRows() {
		return rows;
	}
	public int getUpdateCount() {
		return updateCount;
	}
	public void setUpdateCount(int updateCount) {
		this.updateCount = updateCount;
	}
	public String getMessage() {
		return message;
	}
	public void setMessage(String message) {
		this.message = message;
	}
}
