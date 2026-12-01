package my.model;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

// 객실 유형 하나 (같은 roomType 의 객실들을 묶은 것) : 객실 예약 목록과 결제 화면에서 사용
//   손님은 호실이 아니라 유형을 고르고, 결제 화면에서 전망을 고르면
//   그 유형·전망의 남은 객실 중 호실 번호가 가장 낮은 방이 자동 배정된다.
//   RoomDao.selectTypes() 가 객실을 호실 번호 순서로 add() 해서 만든다.
public class RoomType {
	private Room room;               // 대표 객실 (호실 번호가 가장 낮은 방) : 이름, 크기, 인원, 요금, 설명을 여기서 보여줌
	private int totalCount;          // 이 유형의 객실 수 (인원이 맞는 객실만)
	private int freeCount;           // 검색 기간에 비어 있는 객실 수
	private Map<String, Integer> viewTotal = new LinkedHashMap<String, Integer>();   // 전망 -> 객실 수
	private Map<String, Room> viewFreeRoom = new LinkedHashMap<String, Room>();      // 전망 -> 배정될 객실 (비어 있는 방 중 호실 번호가 가장 낮은 방)
	private Map<String, Integer> viewFree = new LinkedHashMap<String, Integer>();    // 전망 -> 빈 객실 수
	private double ratingSum;        // 평점 x 리뷰 수 합계 (유형 전체 평균을 내려고)
	private int reviewCount;
	private int resCount;

	// 객실 하나 추가 (호실 번호 순서로 불러야 '가장 낮은 번호의 빈 방' 이 배정 객실이 됨)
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
	// 검색 기간에 남은 방이 하나도 없나? (JSP 에서 ${type.soldOut})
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

	// 이 유형에 있는 전망 목록 (시티뷰 → 파크뷰 → 오션뷰 순서)
	public List<String> getViews() {
		List<String> list = new ArrayList<String>();
		for (String v : Room.VIEW_TYPES) {
			if (viewTotal.containsKey(v)) {
				list.add(v);
			}
		}
		return list;
	}
	// "시티뷰 · 파크뷰" 처럼 이어 붙인 글자 (JSP 에서 ${type.viewText})
	public String getViewText() {
		return String.join(" · ", getViews());
	}
	public boolean hasView(String view) {
		return viewTotal.containsKey(view);
	}
	// 그 전망의 빈 객실 수
	public int freeCountOf(String view) {
		return viewFree.containsKey(view) ? viewFree.get(view) : 0;
	}
	// 그 전망으로 예약하면 배정될 객실 (빈 방이 없으면 null)
	public Room freeRoomOf(String view) {
		return viewFreeRoom.get(view);
	}
	// 남은 방이 있는 전망 중 가장 싼 전망 (결제 화면 기본 선택값, 없으면 null)
	public String getFirstFreeView() {
		for (String v : Room.VIEW_TYPES) {
			if (viewFreeRoom.containsKey(v)) {
				return v;
			}
		}
		return null;
	}

	// 목록 카드에 "1박 OO원~" 으로 보여줄 가장 낮은 요금 (할인가 + 전망 요금, 인원 추가 요금 제외)
	//   빈 방이 있으면 빈 방 중에서, 다 찼으면 전체 중에서 가장 낮은 값
	public int getMinPrice() {
		int min = Integer.MAX_VALUE;
		for (Room r : viewFreeRoom.values()) {
			min = Math.min(min, r.getViewSalePrice());
		}
		if (min == Integer.MAX_VALUE) {
			for (String v : getViews()) {
				min = Math.min(min, room.getSalePrice() + room.viewPriceOf(v));
			}
		}
		return min;
	}

	// 객실 예약 목록(room/roomList.jsp) 순서 : 남은 방이 있는 유형 먼저, 그 안에서는 1박 요금이 낮은 순
	//   남은 유형 중 '맨 앞에 와야 할 것' 을 하나씩 꺼내 새 목록에 담는다 (정렬 함수·람다 대신 단순 반복)
	public static List<RoomType> sortForList(List<RoomType> list) {
		List<RoomType> rest = new ArrayList<RoomType>(list);
		List<RoomType> result = new ArrayList<RoomType>();
		while (rest.size() > 0) {
			int first = 0;
			for (int i = 1; i < rest.size(); i++) {
				if (rest.get(i).comesBefore(rest.get(first))) {
					first = i;
				}
			}
			result.add(rest.remove(first));
		}
		return result;
	}

	// 이 유형이 other 보다 목록에서 앞에 와야 하나?
	private boolean comesBefore(RoomType other) {
		if (isSoldOut() != other.isSoldOut()) {
			return !isSoldOut();   // 남은 방이 있는 쪽이 앞
		}
		return getMinPrice() < other.getMinPrice();   // 요금이 같으면 원래 순서(호실 번호 순) 유지
	}
}
