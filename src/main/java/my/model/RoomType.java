package my.model;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

// 객실 유형 하나 (같은 유형 방들을 묶은 것) - 목록 카드 한 장
public class RoomType {
	private Room room;   // 대표 방 (정보 보여주기용)
	private int totalCount;
	private int freeCount;   // 남은 방 수
	private Map<String, Integer> viewTotal = new LinkedHashMap<String, Integer>();
	private Map<String, Room> viewFreeRoom = new LinkedHashMap<String, Room>();   // 전망별로 배정될 방
	private Map<String, Integer> viewFree = new LinkedHashMap<String, Integer>();
	private double ratingSum;
	private int reviewCount;
	private int resCount;

	// 방 하나씩 넣으면서 개수 세기
	public void add(Room r, boolean free) {
		if (room == null) {
			room = r;
		}
		totalCount++;
		String view = r.getViewType();
		viewTotal.put(view, viewTotal.containsKey(view) ? viewTotal.get(view) + 1 : 1);
		if (free) {
			freeCount++;
			viewFree.put(view, viewFree.containsKey(view) ? viewFree.get(view) + 1 : 1);
			// 처음 들어온 빈 방 = 제일 낮은 호실 → 이 방이 배정됨
			if (!viewFreeRoom.containsKey(view)) {
				viewFreeRoom.put(view, r);
			}
		}
		ratingSum += r.getAvgRating() * r.getReviewCount();
		reviewCount += r.getReviewCount();
		resCount += r.getResCount();
	}

	public String getRoomType() {
		return room.getRoomType();
	}
	public Room getRoom() {
		return room;
	}
	public int getTotalCount() {
		return totalCount;
	}
	public int getFreeCount() {
		return freeCount;
	}
	public boolean isSoldOut() {
		return freeCount == 0;
	}
	public int getReviewCount() {
		return reviewCount;
	}
	public double getAvgRating() {
		return reviewCount == 0 ? 0 : ratingSum / reviewCount;
	}
	public int getResCount() {
		return resCount;
	}

	// 시티 → 파크 → 오션 순서로
	public List<String> getViews() {
		List<String> list = new ArrayList<String>();
		for (String v : Room.VIEW_TYPES) {
			if (viewTotal.containsKey(v)) {
				list.add(v);
			}
		}
		return list;
	}
	public String getViewText() {
		String text = "";
		for (String v : getViews()) {
			text += text.equals("") ? v : " · " + v;
		}
		return text;
	}
	// 전망이 하나뿐이면 그 전망 (전망 고르는 단계를 건너뜀), 여러 개면 ""
	public String getOnlyView() {
		List<String> views = getViews();
		return views.size() == 1 ? views.get(0) : "";
	}
	public boolean hasView(String view) {
		return viewTotal.containsKey(view);
	}
	public int freeCountOf(String view) {
		return viewFree.containsKey(view) ? viewFree.get(view) : 0;
	}
	public Room freeRoomOf(String view) {
		return viewFreeRoom.get(view);
	}
	// 결제 화면 처음 열 때 기본으로 골라둘 전망
	public String getFirstFreeView() {
		for (String v : Room.VIEW_TYPES) {
			if (viewFreeRoom.containsKey(v)) {
				return v;
			}
		}
		return null;
	}

	// 카드에 보여줄 "~원부터"
	public int getMinPrice() {
		int min = Integer.MAX_VALUE;
		for (Room r : viewFreeRoom.values()) {
			min = Math.min(min, r.getViewSalePrice());
		}
		// 다 찼으면 남은 방 기준이 없으니 원래 가격으로
		if (min == Integer.MAX_VALUE) {
			for (String v : getViews()) {
				min = Math.min(min, room.getSalePrice() + room.viewPriceOf(v));
			}
		}
		return min;
	}

	// 정렬 값은 이것만 받음
	public static final String[] SORTS = { "price", "priceDesc", "rating", "popular" };

	// 정렬 (람다 대신 반복문으로 제일 앞에 올 걸 하나씩 꺼냄)
	public static List<RoomType> sortForList(List<RoomType> list, String sort) {
		List<RoomType> rest = new ArrayList<RoomType>(list);
		List<RoomType> result = new ArrayList<RoomType>();
		while (rest.size() > 0) {
			int first = 0;
			for (int i = 1; i < rest.size(); i++) {
				if (rest.get(i).comesBefore(rest.get(first), sort)) {
					first = i;
				}
			}
			result.add(rest.remove(first));
		}
		return result;
	}

	private boolean comesBefore(RoomType other, String sort) {
		// 매진은 무조건 뒤로
		if (isSoldOut() != other.isSoldOut()) {
			return !isSoldOut();
		}
		if (sort.equals("priceDesc")) {
			return getMinPrice() > other.getMinPrice();
		}
		if (sort.equals("rating")) {
			return getAvgRating() > other.getAvgRating();
		}
		if (sort.equals("popular")) {
			return getResCount() > other.getResCount();
		}
		return getMinPrice() < other.getMinPrice();   // 기본은 가격 낮은 순
	}
}
