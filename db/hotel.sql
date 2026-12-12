-- =========================================================
--  호텔 예약 사이트 DB 스크립트
--  HeidiSQL에서 이 파일을 열고 전체 실행(F9)하면 됩니다.
--  접속 정보: src/main/java/pool.jocl -> jdbc:mysql://localhost:3306/hotel (root / 12345)
--  다시 실행하면 이 프로젝트 테이블만 지우고 처음부터 새로 만듭니다.
--  샘플 예약 · 쿠폰 날짜는 실행한 날(CURDATE) 기준이라, 발표 당일 한 번 다시 실행하면 시연 화면이 그날에 맞춰집니다.
-- =========================================================

-- 이 프로젝트 전용 hotel 데이터베이스 (없으면 새로 만듦)
CREATE DATABASE IF NOT EXISTS hotel DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
USE hotel;

DROP TABLE IF EXISTS pay_card;
DROP TABLE IF EXISTS guest;
DROP TABLE IF EXISTS member_coupon;
DROP TABLE IF EXISTS translation;
DROP TABLE IF EXISTS faq;
DROP TABLE IF EXISTS qna;
DROP TABLE IF EXISTS review;
DROP TABLE IF EXISTS reservation;
DROP TABLE IF EXISTS coupon;
DROP TABLE IF EXISTS room;
DROP TABLE IF EXISTS member;

-- 회원 : userId가 'admin'이면 관리자, 나머지는 일반 이용자
CREATE TABLE member (
	userId        VARCHAR(50)  NOT NULL,
	password      VARCHAR(50)  NOT NULL,
	name          VARCHAR(50)  NOT NULL,
	phone         VARCHAR(20),
	email         VARCHAR(100),
	registerTime  DATETIME     NOT NULL,
	PRIMARY KEY (userId)
);

-- 객실
CREATE TABLE room (
	roomId        INT          NOT NULL AUTO_INCREMENT,
	roomType      VARCHAR(50)  NOT NULL,          -- 객실 유형 (스탠다드, 디럭스 ...)
	roomNo        VARCHAR(10)  NOT NULL,          -- 호실 (101호 ...)
	roomSize      INT          NOT NULL DEFAULT 0,-- 객실 크기 (평)
	price         INT          NOT NULL,          -- 1박 정가
	discountRate  INT          NOT NULL DEFAULT 0,-- 객실 할인율(%)
	capacity      INT          NOT NULL,          -- 최대 인원
	baseGuests    INT          NOT NULL DEFAULT 2,-- 기준 인원 (이 인원까지는 기본 요금)
	extraPrice    INT          NOT NULL DEFAULT 0,-- 기준 인원을 넘는 1명당 1박 추가 요금
	bedCount      INT          NOT NULL DEFAULT 1,-- 침대 수
	viewType      VARCHAR(20)  NOT NULL DEFAULT '시티뷰',-- 전망 (오션뷰 / 시티뷰 / 파크뷰) : 전망마다 1박 추가 요금이 다름 (Room.getViewPrice)
	amenities     VARCHAR(200) NOT NULL DEFAULT '',-- 편의시설 (쉼표로 구분)
	description   TEXT,
	photo         LONGBLOB,                       -- 사진 파일 내용 (이미지 자체를 DB에 저장)
	photoType     VARCHAR(50),                    -- 사진 종류 (image/jpeg, image/png ...)
	-- 아래 3개는 수업 movie.freq 처럼 예약/리뷰가 생길 때마다 update 로 갱신하는 값
	avgRating     DOUBLE       NOT NULL DEFAULT 0,-- 평균 평점
	reviewCount   INT          NOT NULL DEFAULT 0,-- 리뷰 수
	resCount      INT          NOT NULL DEFAULT 0,-- 예약 수 (인기순 정렬용)
	PRIMARY KEY (roomId)
);

-- 쿠폰 (쿠폰 종류) : 사용 기간(startDate ~ endDate) 안에서만 쓸 수 있음
--   회원은 쿠폰 번호를 입력하지 않고, 쿠폰함(member_coupon)에 받은 쿠폰을 결제 화면에서 골라 쓴다
CREATE TABLE coupon (
	couponCode    VARCHAR(30)  NOT NULL,
	couponName    VARCHAR(100) NOT NULL,
	discountRate  INT          NOT NULL,          -- 할인율(%)
	startDate     DATE         NOT NULL,
	endDate       DATE         NOT NULL,
	issueType     VARCHAR(10)  NOT NULL DEFAULT '다운로드',-- 받는 방법 : 가입축하 / 다운로드 / 관리자지급
	PRIMARY KEY (couponCode)
);

-- 회원이 등록해 둔 투숙객 : 예약할 때 결제 화면에서 골라서 이름·연락처를 바로 채움
CREATE TABLE guest (
	guestId       INT          NOT NULL AUTO_INCREMENT,
	userId        VARCHAR(50)  NOT NULL,          -- 등록한 회원
	name          VARCHAR(50)  NOT NULL,
	phone         VARCHAR(20)  NOT NULL,
	relation      VARCHAR(10)  NOT NULL,          -- 가족 / 배우자 / 친구 / 동료 / 기타
	PRIMARY KEY (guestId)
);

-- 회원이 등록해 둔 결제수단 (모의 결제) : 결제 화면에서 골라서 씀
CREATE TABLE pay_card (
	cardId        INT          NOT NULL AUTO_INCREMENT,
	userId        VARCHAR(50)  NOT NULL,          -- 등록한 회원
	cardCompany   VARCHAR(20)  NOT NULL,          -- 카드사
	cardName      VARCHAR(30)  NOT NULL,          -- 별칭
	last4         CHAR(4)      NOT NULL,          -- 카드번호 끝 4자리 (전체 번호는 저장하지 않음)
	isDefault     TINYINT      NOT NULL DEFAULT 0,-- 결제 화면에서 먼저 선택되는 기본 카드면 1
	PRIMARY KEY (cardId)
);

-- 회원 쿠폰함 : 회원이 받은 디지털 쿠폰 한 장 = 한 줄 (같은 쿠폰은 한 사람에 한 장)
--   쿠폰 이름, 할인율, 기간은 받을 때 복사해 둔다 → join 없이 쿠폰함을 바로 보여줌
CREATE TABLE member_coupon (
	mcId          INT          NOT NULL AUTO_INCREMENT,
	userId        VARCHAR(50)  NOT NULL,
	couponCode    VARCHAR(30)  NOT NULL,
	couponName    VARCHAR(100) NOT NULL,
	discountRate  INT          NOT NULL,
	startDate     DATE         NOT NULL,
	endDate       DATE         NOT NULL,
	used          TINYINT      NOT NULL DEFAULT 0,-- 사용했으면 1 (예약을 취소하면 다시 0)
	usedResId     INT          NOT NULL DEFAULT 0,-- 어느 예약에 썼는지
	issueDate     DATETIME     NOT NULL,
	PRIMARY KEY (mcId)
);

-- 예약 : status 는 '예약완료' 또는 '취소'
CREATE TABLE reservation (
	resId         INT          NOT NULL AUTO_INCREMENT,
	userId        VARCHAR(50)  NOT NULL,
	roomId        INT          NOT NULL,
	roomType      VARCHAR(50)  NOT NULL,          -- 예약할 때의 객실 이름을 같이 저장 (join 없이 바로 보여주려고)
	roomNo        VARCHAR(10)  NOT NULL,
	checkIn       DATE         NOT NULL,
	checkOut      DATE         NOT NULL,
	guests        INT          NOT NULL,          -- 총 투숙 인원 (성인 + 어린이)
	children      INT          NOT NULL DEFAULT 0,-- 그중 어린이 수 (인원 추가 요금 없음, 조식은 반값)
	totalPrice    INT          NOT NULL,          -- 결제 금액 (조식 금액 포함)
	breakfastCount INT         NOT NULL DEFAULT 0,-- 조식 인원 (조식 포함으로 예약하면 투숙 인원, 미포함이면 0)
	breakfastPrice INT         NOT NULL DEFAULT 0,-- 조식 금액 ((성인 x 1인 1박 가격 + 어린이 x 반값) x 박 수)
	couponCode    VARCHAR(30),
	payMethod     VARCHAR(20)  NOT NULL,          -- 카드결제 / 계좌이체
	payDetail     VARCHAR(100),                   -- 결제 상세 (카드사 / 할부, 입금자명 ...) 예약 확인서에 표시
	requestNote   VARCHAR(500),                   -- 고객 요청사항 (없으면 NULL)
	guestName     VARCHAR(50),                    -- 실제 투숙객 이름 (예약자와 다를 수 있음)
	guestPhone    VARCHAR(20),                    -- 투숙객 연락처
	status        VARCHAR(10)  NOT NULL DEFAULT '예약완료',
	reviewed      TINYINT      NOT NULL DEFAULT 0,-- 리뷰를 썼으면 1
	resDate       DATETIME     NOT NULL,
	PRIMARY KEY (resId)
);

-- 리뷰 : 예약 1건당 리뷰 1개
CREATE TABLE review (
	reviewId      INT          NOT NULL AUTO_INCREMENT,
	resId         INT          NOT NULL,
	userId        VARCHAR(50)  NOT NULL,
	roomId        INT          NOT NULL,
	roomType      VARCHAR(50)  NOT NULL,          -- 어느 객실 리뷰인지 바로 보여주려고 같이 저장
	rating        INT          NOT NULL,          -- 1 ~ 5
	content       TEXT         NOT NULL,
	regDate       DATETIME     NOT NULL,
	PRIMARY KEY (reviewId)
);

-- 1:1 문의 : answer 가 NULL 이면 답변 대기
CREATE TABLE qna (
	qnaId         INT          NOT NULL AUTO_INCREMENT,
	userId        VARCHAR(50)  NOT NULL,
	title         VARCHAR(200) NOT NULL,
	content       TEXT         NOT NULL,
	answer        TEXT,
	regDate       DATETIME     NOT NULL,
	answerDate    DATETIME,
	PRIMARY KEY (qnaId)
);

-- 자주 묻는 질문 : 이용자 FAQ 화면과 AI 챗봇 답변 근거로 사용
CREATE TABLE faq (
	faqId         INT          NOT NULL AUTO_INCREMENT,
	category      VARCHAR(20)  NOT NULL,          -- 예약·결제 / 객실 / 시설·서비스 / 회원
	question      VARCHAR(200) NOT NULL,
	answer        TEXT         NOT NULL,
	PRIMARY KEY (faqId)
);

-- 영어 번역 캐시 : 한 번 AI(Ollama)로 번역한 문장을 저장해 두고 다시 씀
CREATE TABLE translation (
	ko            VARCHAR(700) NOT NULL,          -- 화면의 한글 문장
	en            TEXT         NOT NULL,          -- 영어 번역
	PRIMARY KEY (ko)
);

-- ===================== 샘플 데이터 =====================
-- 객실 사진(photo)은 NULL : 화면에서는 객실 유형·전망에 맞는 기본 그림(WebContents/images/rooms/유형-전망.png)이 자동으로 나옵니다.
-- 관리자 화면 [객실 관리 > 수정] 에서 사진을 올리면 DB 에 저장되고, 그 객실은 올린 사진이 대신 나옵니다.

INSERT INTO member VALUES
('admin', '1234', '호텔관리자', '02-1234-5678', 'admin@hotel.com', NOW() - INTERVAL 400 DAY),
('user1', '1234', '홍길동', '010-1111-2222', 'user1@test.com', NOW() - INTERVAL 120 DAY),
('user2', '1234', '김철수', '010-3333-4444', 'user2@test.com', NOW() - INTERVAL 150 DAY),
('user3', '1234', '이영희', '010-2468-1357', 'user3@test.com', NOW() - INTERVAL 210 DAY),
('user4', '1234', '박민준', '010-9753-1246', 'user4@test.com', NOW() - INTERVAL 190 DAY),
('user5', '1234', '최수아', '010-8642-7531', 'user5@test.com', NOW() - INTERVAL 170 DAY),
('user6', '1234', '정우진', '010-1357-9246', 'user6@test.com', NOW() - INTERVAL 160 DAY),
('user7', '1234', '강하늘', '010-5791-3468', 'user7@test.com', NOW() - INTERVAL 140 DAY),
('user8', '1234', '윤서연', '010-4680-2579', 'user8@test.com', NOW() - INTERVAL 100 DAY);

-- 객실 50실, 12종 : 1~8번은 처음 만든 샘플 객실, 나머지는 층별로 추가한 객실
--   avgRating · reviewCount · resCount 는 아래 샘플 예약 · 리뷰와 맞춘 값
--   같은 유형은 크기·요금·인원이 모두 같고 전망만 다르다. 예약할 때 유형 + 전망을 고르면 남은 방 중 호실 번호가 가장 낮은 방이 자동 배정된다.
--   조식은 객실이 아니라 예약 옵션 (결제 화면에서 포함/미포함 선택)
INSERT INTO room (roomType, roomNo, roomSize, price, discountRate, capacity, baseGuests, extraPrice, bedCount, viewType, amenities, description, photo, photoType, avgRating, reviewCount, resCount) VALUES
('스탠다드', '201호', 8, 89000, 0, 2, 2, 20000, 1, '시티뷰', 'WiFi,TV,냉장고', '합리적인 가격의 기본 객실입니다. 혼자 또는 둘이 머물기 좋습니다.', NULL, NULL, 4, 1, 1),
('스탠다드 트윈', '202호', 9, 99000, 10, 2, 2, 20000, 2, '파크뷰', 'WiFi,TV,냉장고', '싱글 침대 두 개가 있는 트윈 객실입니다.', NULL, NULL, 4, 1, 1),
('디럭스', '501호', 12, 139000, 0, 3, 2, 20000, 1, '오션뷰', 'WiFi,TV,욕조', '넓은 공간과 욕조를 갖춘 객실입니다.', NULL, NULL, 4.5, 2, 2),
('디럭스', '502호', 12, 139000, 0, 3, 2, 20000, 1, '시티뷰', 'WiFi,TV,욕조', '넓은 공간과 욕조를 갖춘 객실입니다.', NULL, NULL, 0, 0, 0),
('패밀리', '601호', 18, 199000, 10, 5, 3, 30000, 3, '파크뷰', 'WiFi,TV,주방,세탁기', '가족 단위 투숙객을 위한 넓은 객실입니다.', NULL, NULL, 5, 1, 2),
('스탠다드', '301호', 8, 89000, 0, 2, 2, 20000, 1, '파크뷰', 'WiFi,TV,냉장고', '합리적인 가격의 기본 객실입니다. 혼자 또는 둘이 머물기 좋습니다.', NULL, NULL, 3, 1, 1),
('주니어 스위트', '801호', 20, 239000, 10, 4, 2, 30000, 2, '오션뷰', 'WiFi,TV,욕조,거실', '거실과 침실이 분리된 스위트 객실입니다.', NULL, NULL, 5, 1, 2),
('로열 스위트', '1001호', 35, 429000, 0, 4, 2, 50000, 2, '오션뷰', 'WiFi,TV,욕조,거실,주방', '최상층에 위치한 최고급 객실입니다.', NULL, NULL, 5, 1, 3),
('스탠다드', '203호', 8, 89000, 0, 2, 2, 20000, 1, '시티뷰', 'WiFi,TV,냉장고', '합리적인 가격의 기본 객실입니다. 혼자 또는 둘이 머물기 좋습니다.', NULL, NULL, 4, 1, 1),
('스탠다드', '204호', 8, 89000, 0, 2, 2, 20000, 1, '파크뷰', 'WiFi,TV,냉장고', '합리적인 가격의 기본 객실입니다. 혼자 또는 둘이 머물기 좋습니다.', NULL, NULL, 0, 0, 0),
('스탠다드 트윈', '205호', 9, 99000, 10, 2, 2, 20000, 2, '파크뷰', 'WiFi,TV,냉장고', '싱글 침대 두 개가 있는 트윈 객실입니다.', NULL, NULL, 4, 1, 1),
('슈페리어 트리플', '206호', 11, 121000, 0, 3, 3, 20000, 2, '파크뷰', 'WiFi,TV,냉장고', '더블 침대와 싱글 침대가 있어 세 명이 함께 머물기 좋은 객실입니다.', NULL, NULL, 4, 1, 1),
('스탠다드', '302호', 8, 89000, 0, 2, 2, 20000, 1, '파크뷰', 'WiFi,TV,냉장고', '합리적인 가격의 기본 객실입니다. 혼자 또는 둘이 머물기 좋습니다.', NULL, NULL, 0, 0, 0),
('패밀리', '303호', 18, 199000, 10, 5, 3, 30000, 3, '파크뷰', 'WiFi,TV,주방,세탁기', '가족 단위 투숙객을 위한 넓은 객실입니다.', NULL, NULL, 4, 1, 2),
('패밀리', '304호', 18, 199000, 10, 5, 3, 30000, 3, '파크뷰', 'WiFi,TV,주방,세탁기', '가족 단위 투숙객을 위한 넓은 객실입니다.', NULL, NULL, 0, 0, 1),
('스탠다드', '305호', 8, 89000, 0, 2, 2, 20000, 1, '시티뷰', 'WiFi,TV,냉장고', '합리적인 가격의 기본 객실입니다. 혼자 또는 둘이 머물기 좋습니다.', NULL, NULL, 0, 0, 0),
('슈페리어 트리플', '306호', 11, 121000, 0, 3, 3, 20000, 2, '파크뷰', 'WiFi,TV,냉장고', '더블 침대와 싱글 침대가 있어 세 명이 함께 머물기 좋은 객실입니다.', NULL, NULL, 0, 0, 0),
('스탠다드 트윈', '307호', 9, 99000, 10, 2, 2, 20000, 2, '파크뷰', 'WiFi,TV,냉장고', '싱글 침대 두 개가 있는 트윈 객실입니다.', NULL, NULL, 0, 0, 0),
('디럭스', '401호', 12, 139000, 0, 3, 2, 20000, 1, '시티뷰', 'WiFi,TV,욕조', '넓은 공간과 욕조를 갖춘 객실입니다.', NULL, NULL, 4, 1, 1),
('디럭스', '402호', 12, 139000, 0, 3, 2, 20000, 1, '파크뷰', 'WiFi,TV,욕조', '넓은 공간과 욕조를 갖춘 객실입니다.', NULL, NULL, 0, 0, 1),
('한실 온돌', '403호', 14, 163000, 10, 4, 2, 20000, 0, '파크뷰', 'WiFi,TV,온돌,다도세트', '침대 대신 따뜻한 온돌 바닥에 요를 깔아 드리는 한옥 감성 객실입니다.', NULL, NULL, 5, 1, 2),
('한실 온돌', '404호', 14, 163000, 10, 4, 2, 20000, 0, '시티뷰', 'WiFi,TV,온돌,다도세트', '침대 대신 따뜻한 온돌 바닥에 요를 깔아 드리는 한옥 감성 객실입니다.', NULL, NULL, 4, 1, 2),
('슈페리어 트리플', '405호', 11, 121000, 0, 3, 3, 20000, 2, '시티뷰', 'WiFi,TV,냉장고', '더블 침대와 싱글 침대가 있어 세 명이 함께 머물기 좋은 객실입니다.', NULL, NULL, 0, 0, 0),
('스탠다드 트윈', '406호', 9, 99000, 10, 2, 2, 20000, 2, '시티뷰', 'WiFi,TV,냉장고', '싱글 침대 두 개가 있는 트윈 객실입니다.', NULL, NULL, 0, 0, 0),
('디럭스', '503호', 12, 139000, 0, 3, 2, 20000, 1, '파크뷰', 'WiFi,TV,욕조', '넓은 공간과 욕조를 갖춘 객실입니다.', NULL, NULL, 0, 0, 0),
('디럭스', '504호', 12, 139000, 0, 3, 2, 20000, 1, '오션뷰', 'WiFi,TV,욕조', '넓은 공간과 욕조를 갖춘 객실입니다.', NULL, NULL, 5, 1, 2),
('디럭스 테라스', '505호', 15, 179000, 10, 3, 2, 30000, 1, '오션뷰', 'WiFi,TV,욕조,테라스', '바다를 바라보는 개인 테라스가 딸린 객실입니다.', NULL, NULL, 5, 1, 2),
('디럭스 테라스', '506호', 15, 179000, 10, 3, 2, 30000, 1, '오션뷰', 'WiFi,TV,욕조,테라스', '바다를 바라보는 개인 테라스가 딸린 객실입니다.', NULL, NULL, 5, 1, 1),
('패밀리', '602호', 18, 199000, 10, 5, 3, 30000, 3, '파크뷰', 'WiFi,TV,주방,세탁기', '가족 단위 투숙객을 위한 넓은 객실입니다.', NULL, NULL, 0, 0, 0),
('패밀리', '603호', 18, 199000, 10, 5, 3, 30000, 3, '오션뷰', 'WiFi,TV,주방,세탁기', '가족 단위 투숙객을 위한 넓은 객실입니다.', NULL, NULL, 5, 1, 1),
('복층 로프트', '604호', 16, 197000, 5, 4, 2, 25000, 2, '시티뷰', 'WiFi,TV,복층,거실,빔프로젝터', '아래층 거실과 위층 침실로 나뉜 복층 객실입니다. 빔프로젝터로 영화를 볼 수 있습니다.', NULL, NULL, 4, 1, 2),
('복층 로프트', '605호', 16, 197000, 5, 4, 2, 25000, 2, '파크뷰', 'WiFi,TV,복층,거실,빔프로젝터', '아래층 거실과 위층 침실로 나뉜 복층 객실입니다. 빔프로젝터로 영화를 볼 수 있습니다.', NULL, NULL, 5, 1, 2),
('디럭스', '606호', 12, 139000, 0, 3, 2, 20000, 1, '시티뷰', 'WiFi,TV,욕조', '넓은 공간과 욕조를 갖춘 객실입니다.', NULL, NULL, 0, 0, 1),
('디럭스', '701호', 12, 139000, 0, 3, 2, 20000, 1, '파크뷰', 'WiFi,TV,욕조', '넓은 공간과 욕조를 갖춘 객실입니다.', NULL, NULL, 0, 0, 0),
('이그제큐티브 킹', '702호', 15, 239000, 15, 2, 2, 0, 1, '시티뷰', 'WiFi,TV,욕조,킹베드,안마의자', '킹 사이즈 침대와 안마의자를 갖춘 고층 비즈니스 객실입니다.', NULL, NULL, 4, 1, 2),
('이그제큐티브 킹', '703호', 15, 239000, 15, 2, 2, 0, 1, '시티뷰', 'WiFi,TV,욕조,킹베드,안마의자', '킹 사이즈 침대와 안마의자를 갖춘 고층 비즈니스 객실입니다.', NULL, NULL, 0, 0, 1),
('패밀리', '704호', 18, 199000, 10, 5, 3, 30000, 3, '파크뷰', 'WiFi,TV,주방,세탁기', '가족 단위 투숙객을 위한 넓은 객실입니다.', NULL, NULL, 0, 0, 0),
('디럭스', '705호', 12, 139000, 0, 3, 2, 20000, 1, '오션뷰', 'WiFi,TV,욕조', '넓은 공간과 욕조를 갖춘 객실입니다.', NULL, NULL, 5, 1, 1),
('디럭스 테라스', '706호', 15, 179000, 10, 3, 2, 30000, 1, '오션뷰', 'WiFi,TV,욕조,테라스', '바다를 바라보는 개인 테라스가 딸린 객실입니다.', NULL, NULL, 4, 1, 1),
('주니어 스위트', '802호', 20, 239000, 10, 4, 2, 30000, 2, '오션뷰', 'WiFi,TV,욕조,거실', '거실과 침실이 분리된 스위트 객실입니다.', NULL, NULL, 4, 1, 1),
('스파 스위트', '803호', 22, 319000, 10, 2, 2, 0, 1, '오션뷰', 'WiFi,TV,스파욕조,거실,테라스', '바다가 보이는 스파 욕조가 있는 커플 전용 스위트입니다.', NULL, NULL, 5, 1, 2),
('디럭스', '804호', 12, 139000, 0, 3, 2, 20000, 1, '시티뷰', 'WiFi,TV,욕조', '넓은 공간과 욕조를 갖춘 객실입니다.', NULL, NULL, 0, 0, 0),
('이그제큐티브 킹', '805호', 15, 239000, 15, 2, 2, 0, 1, '시티뷰', 'WiFi,TV,욕조,킹베드,안마의자', '킹 사이즈 침대와 안마의자를 갖춘 고층 비즈니스 객실입니다.', NULL, NULL, 0, 0, 0),
('주니어 스위트', '901호', 20, 239000, 10, 4, 2, 30000, 2, '오션뷰', 'WiFi,TV,욕조,거실', '거실과 침실이 분리된 스위트 객실입니다.', NULL, NULL, 0, 0, 0),
('스파 스위트', '902호', 22, 319000, 10, 2, 2, 0, 1, '오션뷰', 'WiFi,TV,스파욕조,거실,테라스', '바다가 보이는 스파 욕조가 있는 커플 전용 스위트입니다.', NULL, NULL, 5, 1, 1),
('스파 스위트', '903호', 22, 319000, 10, 2, 2, 0, 1, '오션뷰', 'WiFi,TV,스파욕조,거실,테라스', '바다가 보이는 스파 욕조가 있는 커플 전용 스위트입니다.', NULL, NULL, 4, 1, 1),
('디럭스', '904호', 12, 139000, 0, 3, 2, 20000, 1, '파크뷰', 'WiFi,TV,욕조', '넓은 공간과 욕조를 갖춘 객실입니다.', NULL, NULL, 0, 0, 0),
('주니어 스위트', '905호', 20, 239000, 10, 4, 2, 30000, 2, '오션뷰', 'WiFi,TV,욕조,거실', '거실과 침실이 분리된 스위트 객실입니다.', NULL, NULL, 0, 0, 0),
('로열 스위트', '1002호', 35, 429000, 0, 4, 2, 50000, 2, '오션뷰', 'WiFi,TV,욕조,거실,주방', '최상층에 위치한 최고급 객실입니다.', NULL, NULL, 5, 1, 3),
('스파 스위트', '1003호', 22, 319000, 10, 2, 2, 0, 1, '오션뷰', 'WiFi,TV,스파욕조,거실,테라스', '바다가 보이는 스파 욕조가 있는 커플 전용 스위트입니다.', NULL, NULL, 0, 0, 0);

-- 쿠폰 : 사용 기간도 실행한 날 기준
INSERT INTO coupon (couponCode, couponName, discountRate, startDate, endDate, issueType) VALUES
('WELCOME10', '신규 회원 10% 할인', 10, CURDATE() - INTERVAL 365 DAY, CURDATE() + INTERVAL 365 DAY, '가입축하'),
('WINTER20', '시즌 한정 20% 할인', 20, CURDATE() - INTERVAL 20 DAY, CURDATE() + INTERVAL 70 DAY, '다운로드'),
('OCEAN15', '오션뷰 기념 15% 할인', 15, CURDATE() - INTERVAL 40 DAY, CURDATE() + INTERVAL 110 DAY, '다운로드'),
('THANKS5', '감사 쿠폰 5% 할인', 5, CURDATE() - INTERVAL 365 DAY, CURDATE() + INTERVAL 365 DAY, '관리자지급'),
('EXPIRED5', '만료된 쿠폰(테스트용)', 5, CURDATE() - INTERVAL 400 DAY, CURDATE() - INTERVAL 35 DAY, '다운로드');

-- 쿠폰함 : user1 은 쓴 쿠폰(감사 쿠폰) · 쓸 수 있는 쿠폰 · 지난 쿠폰이 섞여 있고, 오션뷰 쿠폰은 [쿠폰 받기] 에 나옴
INSERT INTO member_coupon (userId, couponCode, couponName, discountRate, startDate, endDate, used, usedResId, issueDate) VALUES
('user1', 'WELCOME10', '신규 회원 10% 할인', 10, CURDATE() - INTERVAL 365 DAY, CURDATE() + INTERVAL 365 DAY, 0, 0, CURDATE() - INTERVAL 115 DAY + INTERVAL 10 HOUR),
('user1', 'WINTER20', '시즌 한정 20% 할인', 20, CURDATE() - INTERVAL 20 DAY, CURDATE() + INTERVAL 70 DAY, 0, 0, CURDATE() - INTERVAL 10 DAY + INTERVAL 10 HOUR),
('user1', 'EXPIRED5', '만료된 쿠폰(테스트용)', 5, CURDATE() - INTERVAL 400 DAY, CURDATE() - INTERVAL 35 DAY, 0, 0, CURDATE() - INTERVAL 200 DAY + INTERVAL 10 HOUR),
('user1', 'THANKS5', '감사 쿠폰 5% 할인', 5, CURDATE() - INTERVAL 365 DAY, CURDATE() + INTERVAL 365 DAY, 1, 47, CURDATE() - INTERVAL 30 DAY + INTERVAL 10 HOUR),
('user2', 'WELCOME10', '신규 회원 10% 할인', 10, CURDATE() - INTERVAL 365 DAY, CURDATE() + INTERVAL 365 DAY, 0, 0, CURDATE() - INTERVAL 150 DAY + INTERVAL 10 HOUR),
('user3', 'WELCOME10', '신규 회원 10% 할인', 10, CURDATE() - INTERVAL 365 DAY, CURDATE() + INTERVAL 365 DAY, 0, 0, CURDATE() - INTERVAL 210 DAY + INTERVAL 10 HOUR),
('user4', 'WELCOME10', '신규 회원 10% 할인', 10, CURDATE() - INTERVAL 365 DAY, CURDATE() + INTERVAL 365 DAY, 0, 0, CURDATE() - INTERVAL 190 DAY + INTERVAL 10 HOUR),
('user5', 'WELCOME10', '신규 회원 10% 할인', 10, CURDATE() - INTERVAL 365 DAY, CURDATE() + INTERVAL 365 DAY, 0, 0, CURDATE() - INTERVAL 170 DAY + INTERVAL 10 HOUR),
('user6', 'WELCOME10', '신규 회원 10% 할인', 10, CURDATE() - INTERVAL 365 DAY, CURDATE() + INTERVAL 365 DAY, 0, 0, CURDATE() - INTERVAL 160 DAY + INTERVAL 10 HOUR),
('user7', 'WELCOME10', '신규 회원 10% 할인', 10, CURDATE() - INTERVAL 365 DAY, CURDATE() + INTERVAL 365 DAY, 0, 0, CURDATE() - INTERVAL 140 DAY + INTERVAL 10 HOUR),
('user8', 'WELCOME10', '신규 회원 10% 할인', 10, CURDATE() - INTERVAL 365 DAY, CURDATE() + INTERVAL 365 DAY, 0, 0, CURDATE() - INTERVAL 100 DAY + INTERVAL 10 HOUR),
('user5', 'OCEAN15', '오션뷰 기념 15% 할인', 15, CURDATE() - INTERVAL 40 DAY, CURDATE() + INTERVAL 110 DAY, 0, 0, CURDATE() - INTERVAL 12 DAY + INTERVAL 10 HOUR);

-- 예약 : 오늘 기준 지난 숙박 · 투숙 중 · 앞으로의 예약
--   오늘~내일 검색 → 로열 스위트 · 복층 로프트 SOLD OUT, 이그제큐티브 킹 남은 1실 / 일주일 뒤 2박 → 로열 스위트 · 한실 온돌 SOLD OUT
--   user1 : 리뷰 쓸 지난 숙박 1건, 리뷰 쓴 숙박 1건, 취소 가능한 예약 1건, 취소한 예약 1건
INSERT INTO reservation (userId, roomId, roomType, roomNo, checkIn, checkOut, guests, children, totalPrice, breakfastCount, breakfastPrice, couponCode, payMethod, payDetail, requestNote, guestName, guestPhone, status, reviewed, resDate) VALUES
('user3', 8, '로열 스위트', '1001호', CURDATE() - INTERVAL 140 DAY, CURDATE() - INTERVAL 138 DAY, 2, 0, 1038000, 2, 80000, NULL, '일반결제', '현대카드 / 일시불', NULL, '이영희', '010-2468-1357', '예약완료', 1, CURDATE() - INTERVAL 152 DAY + INTERVAL 14 HOUR),
('user4', 41, '스파 스위트', '803호', CURDATE() - INTERVAL 130 DAY, CURDATE() - INTERVAL 129 DAY, 2, 0, 337100, 0, 0, NULL, '일반결제', '현대카드 / 일시불', NULL, '박민준', '010-9753-1246', '예약완료', 1, CURDATE() - INTERVAL 142 DAY + INTERVAL 14 HOUR),
('user6', 1, '스탠다드', '201호', CURDATE() - INTERVAL 120 DAY, CURDATE() - INTERVAL 119 DAY, 1, 0, 89000, 0, 0, NULL, '일반결제', '현대카드 / 일시불', NULL, '정우진', '010-1357-9246', '예약완료', 1, CURDATE() - INTERVAL 132 DAY + INTERVAL 14 HOUR),
('user3', 2, '스탠다드 트윈', '202호', CURDATE() - INTERVAL 110 DAY, CURDATE() - INTERVAL 108 DAY, 2, 0, 218200, 0, 0, NULL, '일반결제', '현대카드 / 일시불', NULL, '이영희', '010-2468-1357', '예약완료', 1, CURDATE() - INTERVAL 122 DAY + INTERVAL 14 HOUR),
('user7', 27, '디럭스 테라스', '505호', CURDATE() - INTERVAL 105 DAY, CURDATE() - INTERVAL 103 DAY, 2, 0, 502200, 2, 80000, NULL, '일반결제', '현대카드 / 일시불', NULL, '강하늘', '010-5791-3468', '예약완료', 1, CURDATE() - INTERVAL 117 DAY + INTERVAL 14 HOUR),
('user4', 5, '패밀리', '601호', CURDATE() - INTERVAL 100 DAY, CURDATE() - INTERVAL 98 DAY, 4, 1, 538200, 4, 140000, NULL, '일반결제', '현대카드 / 일시불', NULL, '박민준', '010-9753-1246', '예약완료', 1, CURDATE() - INTERVAL 112 DAY + INTERVAL 14 HOUR),
('user2', 3, '디럭스', '501호', CURDATE() - INTERVAL 95 DAY, CURDATE() - INTERVAL 93 DAY, 3, 0, 538000, 3, 120000, NULL, '계좌이체', '입금자 김철수 · 잠잠은행 000-0000-0000', NULL, '김철수', '010-3333-4444', '예약완료', 1, CURDATE() - INTERVAL 107 DAY + INTERVAL 14 HOUR),
('user5', 35, '이그제큐티브 킹', '702호', CURDATE() - INTERVAL 95 DAY, CURDATE() - INTERVAL 94 DAY, 1, 0, 203150, 0, 0, NULL, '일반결제', '현대카드 / 일시불', NULL, '최수아', '010-8642-7531', '예약완료', 1, CURDATE() - INTERVAL 107 DAY + INTERVAL 14 HOUR),
('user6', 21, '한실 온돌', '403호', CURDATE() - INTERVAL 90 DAY, CURDATE() - INTERVAL 88 DAY, 4, 0, 573400, 4, 160000, NULL, '일반결제', '현대카드 / 일시불', NULL, '정우진', '010-1357-9246', '예약완료', 1, CURDATE() - INTERVAL 102 DAY + INTERVAL 14 HOUR),
('user2', 7, '주니어 스위트', '801호', CURDATE() - INTERVAL 85 DAY, CURDATE() - INTERVAL 83 DAY, 2, 0, 610200, 2, 80000, NULL, '일반결제', '현대카드 / 일시불', NULL, '김철수', '010-3333-4444', '예약완료', 1, CURDATE() - INTERVAL 97 DAY + INTERVAL 14 HOUR),
('user3', 26, '디럭스', '504호', CURDATE() - INTERVAL 80 DAY, CURDATE() - INTERVAL 79 DAY, 2, 0, 189000, 0, 0, NULL, '일반결제', '현대카드 / 일시불', NULL, '이영희', '010-2468-1357', '예약완료', 1, CURDATE() - INTERVAL 92 DAY + INTERVAL 14 HOUR),
('user5', 49, '로열 스위트', '1002호', CURDATE() - INTERVAL 75 DAY, CURDATE() - INTERVAL 74 DAY, 2, 0, 479000, 0, 0, NULL, '일반결제', '현대카드 / 일시불', NULL, '최수아', '010-8642-7531', '예약완료', 1, CURDATE() - INTERVAL 87 DAY + INTERVAL 14 HOUR),
('user7', 6, '스탠다드', '301호', CURDATE() - INTERVAL 70 DAY, CURDATE() - INTERVAL 68 DAY, 2, 0, 218000, 0, 0, NULL, '일반결제', '현대카드 / 일시불', NULL, '강하늘', '010-5791-3468', '예약완료', 1, CURDATE() - INTERVAL 82 DAY + INTERVAL 14 HOUR),
('user6', 14, '패밀리', '303호', CURDATE() - INTERVAL 65 DAY, CURDATE() - INTERVAL 64 DAY, 4, 2, 259100, 4, 60000, NULL, '일반결제', '현대카드 / 일시불', NULL, '정우진', '010-1357-9246', '예약완료', 1, CURDATE() - INTERVAL 77 DAY + INTERVAL 14 HOUR),
('user1', 3, '디럭스', '501호', CURDATE() - INTERVAL 60 DAY, CURDATE() - INTERVAL 58 DAY, 2, 0, 458000, 2, 80000, NULL, '일반결제', '신한카드 / 일시불', NULL, '홍길동', '010-1111-2222', '예약완료', 1, CURDATE() - INTERVAL 72 DAY + INTERVAL 14 HOUR),
('user3', 31, '복층 로프트', '604호', CURDATE() - INTERVAL 60 DAY, CURDATE() - INTERVAL 58 DAY, 3, 0, 424300, 0, 0, NULL, '일반결제', '현대카드 / 일시불', NULL, '이영희', '010-2468-1357', '예약완료', 1, CURDATE() - INTERVAL 72 DAY + INTERVAL 14 HOUR),
('user7', 45, '스파 스위트', '902호', CURDATE() - INTERVAL 58 DAY, CURDATE() - INTERVAL 56 DAY, 2, 0, 754200, 2, 80000, NULL, '일반결제', '현대카드 / 일시불', NULL, '강하늘', '010-5791-3468', '예약완료', 1, CURDATE() - INTERVAL 70 DAY + INTERVAL 14 HOUR),
('user8', 12, '슈페리어 트리플', '206호', CURDATE() - INTERVAL 55 DAY, CURDATE() - INTERVAL 54 DAY, 3, 0, 141000, 0, 0, NULL, '일반결제', '현대카드 / 일시불', NULL, '윤서연', '010-4680-2579', '예약완료', 1, CURDATE() - INTERVAL 67 DAY + INTERVAL 14 HOUR),
('user5', 11, '스탠다드 트윈', '205호', CURDATE() - INTERVAL 50 DAY, CURDATE() - INTERVAL 49 DAY, 2, 0, 109100, 0, 0, NULL, '일반결제', '현대카드 / 일시불', NULL, '최수아', '010-8642-7531', '예약완료', 1, CURDATE() - INTERVAL 62 DAY + INTERVAL 14 HOUR),
('user2', 28, '디럭스 테라스', '506호', CURDATE() - INTERVAL 48 DAY, CURDATE() - INTERVAL 47 DAY, 2, 0, 211100, 0, 0, NULL, '일반결제', '현대카드 / 일시불', NULL, '김철수', '010-3333-4444', '예약완료', 1, CURDATE() - INTERVAL 60 DAY + INTERVAL 14 HOUR),
('user4', 19, '디럭스', '401호', CURDATE() - INTERVAL 45 DAY, CURDATE() - INTERVAL 43 DAY, 2, 0, 358000, 2, 80000, NULL, '일반결제', '현대카드 / 일시불', NULL, '박민준', '010-9753-1246', '예약완료', 1, CURDATE() - INTERVAL 57 DAY + INTERVAL 14 HOUR),
('user8', 30, '패밀리', '603호', CURDATE() - INTERVAL 40 DAY, CURDATE() - INTERVAL 38 DAY, 4, 0, 678200, 4, 160000, NULL, '일반결제', '현대카드 / 일시불', NULL, '윤서연', '010-4680-2579', '예약완료', 1, CURDATE() - INTERVAL 52 DAY + INTERVAL 14 HOUR),
('user7', 40, '주니어 스위트', '802호', CURDATE() - INTERVAL 35 DAY, CURDATE() - INTERVAL 34 DAY, 2, 0, 265100, 0, 0, NULL, '일반결제', '현대카드 / 일시불', NULL, '강하늘', '010-5791-3468', '예약완료', 1, CURDATE() - INTERVAL 47 DAY + INTERVAL 14 HOUR),
('user2', 15, '패밀리', '304호', CURDATE() - INTERVAL 33 DAY, CURDATE() - INTERVAL 31 DAY, 4, 0, 618200, 4, 160000, NULL, '일반결제', '현대카드 / 일시불', NULL, '김철수', '010-3333-4444', '예약완료', 0, CURDATE() - INTERVAL 45 DAY + INTERVAL 14 HOUR),
('user5', 38, '디럭스', '705호', CURDATE() - INTERVAL 30 DAY, CURDATE() - INTERVAL 29 DAY, 2, 0, 189000, 0, 0, NULL, '일반결제', '현대카드 / 일시불', NULL, '최수아', '010-8642-7531', '예약완료', 1, CURDATE() - INTERVAL 42 DAY + INTERVAL 14 HOUR),
('user6', 33, '디럭스', '606호', CURDATE() - INTERVAL 28 DAY, CURDATE() - INTERVAL 27 DAY, 2, 0, 139000, 0, 0, NULL, '일반결제', '현대카드 / 일시불', NULL, '정우진', '010-1357-9246', '예약완료', 0, CURDATE() - INTERVAL 40 DAY + INTERVAL 14 HOUR),
('user8', 9, '스탠다드', '203호', CURDATE() - INTERVAL 25 DAY, CURDATE() - INTERVAL 24 DAY, 2, 0, 129000, 2, 40000, NULL, '일반결제', '현대카드 / 일시불', NULL, '윤서연', '010-4680-2579', '예약완료', 1, CURDATE() - INTERVAL 37 DAY + INTERVAL 14 HOUR),
('user3', 46, '스파 스위트', '903호', CURDATE() - INTERVAL 22 DAY, CURDATE() - INTERVAL 21 DAY, 2, 0, 337100, 0, 0, NULL, '일반결제', '현대카드 / 일시불', NULL, '이영희', '010-2468-1357', '예약완료', 1, CURDATE() - INTERVAL 34 DAY + INTERVAL 14 HOUR),
('user4', 22, '한실 온돌', '404호', CURDATE() - INTERVAL 20 DAY, CURDATE() - INTERVAL 19 DAY, 3, 0, 166700, 0, 0, NULL, '일반결제', '현대카드 / 일시불', NULL, '박민준', '010-9753-1246', '예약완료', 1, CURDATE() - INTERVAL 32 DAY + INTERVAL 14 HOUR),
('user6', 39, '디럭스 테라스', '706호', CURDATE() - INTERVAL 15 DAY, CURDATE() - INTERVAL 14 DAY, 2, 0, 211100, 0, 0, NULL, '일반결제', '현대카드 / 일시불', NULL, '정우진', '010-1357-9246', '예약완료', 1, CURDATE() - INTERVAL 27 DAY + INTERVAL 14 HOUR),
('user8', 32, '복층 로프트', '605호', CURDATE() - INTERVAL 12 DAY, CURDATE() - INTERVAL 11 DAY, 2, 0, 207150, 0, 0, NULL, '일반결제', '현대카드 / 일시불', NULL, '윤서연', '010-4680-2579', '예약완료', 1, CURDATE() - INTERVAL 24 DAY + INTERVAL 14 HOUR),
('user5', 20, '디럭스', '402호', CURDATE() - INTERVAL 10 DAY, CURDATE() - INTERVAL 9 DAY, 2, 0, 159000, 0, 0, NULL, '일반결제', '현대카드 / 일시불', NULL, '최수아', '010-8642-7531', '예약완료', 0, CURDATE() - INTERVAL 22 DAY + INTERVAL 14 HOUR),
('user1', 7, '주니어 스위트', '801호', CURDATE() - INTERVAL 6 DAY, CURDATE() - INTERVAL 4 DAY, 2, 0, 610200, 2, 80000, NULL, '일반결제', '신한카드 / 일시불', '창가 쪽 소파 자리 부탁드려요.', '홍길동', '010-1111-2222', '예약완료', 0, CURDATE() - INTERVAL 18 DAY + INTERVAL 14 HOUR),
('user6', 32, '복층 로프트', '605호', CURDATE() - INTERVAL 2 DAY, CURDATE() + INTERVAL 1 DAY, 2, 0, 741450, 2, 120000, NULL, '일반결제', '현대카드 / 일시불', NULL, '정우진', '010-1357-9246', '예약완료', 0, CURDATE() - INTERVAL 5 DAY + INTERVAL 14 HOUR),
('user3', 8, '로열 스위트', '1001호', CURDATE() - INTERVAL 1 DAY, CURDATE() + INTERVAL 2 DAY, 2, 0, 1557000, 2, 120000, NULL, '일반결제', '현대카드 / 일시불', '늦은 체크인 (21시 이후)', '이영희', '010-2468-1357', '예약완료', 0, CURDATE() - INTERVAL 4 DAY + INTERVAL 14 HOUR),
('user2', 26, '디럭스', '504호', CURDATE() - INTERVAL 1 DAY, CURDATE() + INTERVAL 1 DAY, 2, 0, 458000, 2, 80000, NULL, '일반결제', '현대카드 / 일시불', NULL, '김철수', '010-3333-4444', '예약완료', 0, CURDATE() - INTERVAL 4 DAY + INTERVAL 14 HOUR),
('user8', 36, '이그제큐티브 킹', '703호', CURDATE() - INTERVAL 1 DAY, CURDATE() + INTERVAL 1 DAY, 2, 0, 486300, 2, 80000, NULL, '일반결제', '현대카드 / 일시불', NULL, '윤서연', '010-4680-2579', '예약완료', 0, CURDATE() - INTERVAL 4 DAY + INTERVAL 14 HOUR),
('user5', 31, '복층 로프트', '604호', CURDATE(), CURDATE() + INTERVAL 2 DAY, 3, 0, 544300, 3, 120000, NULL, '계좌이체', '입금자 최수아 · 잠잠은행 000-0000-0000', '높은 층 희망', '최수아', '010-8642-7531', '예약완료', 0, CURDATE() - INTERVAL 3 DAY + INTERVAL 14 HOUR),
('user7', 35, '이그제큐티브 킹', '702호', CURDATE(), CURDATE() + INTERVAL 1 DAY, 2, 0, 203150, 0, 0, NULL, '일반결제', '현대카드 / 일시불', '조용한 객실 희망', '강하늘', '010-5791-3468', '예약완료', 0, CURDATE() - INTERVAL 3 DAY + INTERVAL 14 HOUR),
('user4', 49, '로열 스위트', '1002호', CURDATE(), CURDATE() + INTERVAL 2 DAY, 3, 1, 1058000, 3, 100000, NULL, '간편결제', '신한카드 ****1234 / 일시불', '결혼기념일이에요. 케이크 준비가 가능할까요?', '박민준', '010-9753-1246', '예약완료', 0, CURDATE() - INTERVAL 3 DAY + INTERVAL 14 HOUR),
('user5', 41, '스파 스위트', '803호', CURDATE() + INTERVAL 3 DAY, CURDATE() + INTERVAL 4 DAY, 2, 0, 337100, 0, 0, NULL, '일반결제', '현대카드 / 일시불', '기념일 (케이크 문의)', '최수아', '010-8642-7531', '예약완료', 0, CURDATE() - INTERVAL 9 DAY + INTERVAL 14 HOUR),
('user7', 14, '패밀리', '303호', CURDATE() + INTERVAL 5 DAY, CURDATE() + INTERVAL 7 DAY, 4, 2, 518200, 4, 120000, NULL, '일반결제', '현대카드 / 일시불', NULL, '강하늘', '010-5791-3468', '예약완료', 0, CURDATE() - INTERVAL 7 DAY + INTERVAL 14 HOUR),
('user2', 8, '로열 스위트', '1001호', CURDATE() + INTERVAL 7 DAY, CURDATE() + INTERVAL 9 DAY, 2, 0, 1038000, 2, 80000, NULL, '일반결제', '현대카드 / 일시불', NULL, '김철수', '010-3333-4444', '예약완료', 0, CURDATE() - INTERVAL 5 DAY + INTERVAL 14 HOUR),
('user3', 21, '한실 온돌', '403호', CURDATE() + INTERVAL 7 DAY, CURDATE() + INTERVAL 9 DAY, 4, 0, 573400, 4, 160000, NULL, '간편결제', '신한카드 ****1234 / 일시불', NULL, '이영희', '010-2468-1357', '예약완료', 0, CURDATE() - INTERVAL 5 DAY + INTERVAL 14 HOUR),
('user8', 22, '한실 온돌', '404호', CURDATE() + INTERVAL 7 DAY, CURDATE() + INTERVAL 9 DAY, 2, 0, 293400, 0, 0, NULL, '일반결제', '현대카드 / 일시불', NULL, '윤서연', '010-4680-2579', '예약완료', 0, CURDATE() - INTERVAL 5 DAY + INTERVAL 14 HOUR),
('user6', 49, '로열 스위트', '1002호', CURDATE() + INTERVAL 7 DAY, CURDATE() + INTERVAL 9 DAY, 3, 0, 1058000, 0, 0, NULL, '계좌이체', '입금자 정우진 · 잠잠은행 000-0000-0000', NULL, '정우진', '010-1357-9246', '예약완료', 0, CURDATE() - INTERVAL 5 DAY + INTERVAL 14 HOUR),
('user1', 5, '패밀리', '601호', CURDATE() + INTERVAL 12 DAY, CURDATE() + INTERVAL 14 DAY, 4, 2, 498290, 4, 120000, 'THANKS5', '일반결제', '신한카드 / 일시불', '아기 침대 요청, 높은 층 희망', '홍어머니', '010-5555-6666', '예약완료', 0, CURDATE() + INTERVAL 14 HOUR),
('user2', 27, '디럭스 테라스', '505호', CURDATE() + INTERVAL 20 DAY, CURDATE() + INTERVAL 22 DAY, 2, 0, 422200, 0, 0, NULL, '일반결제', '현대카드 / 일시불', NULL, '김철수', '010-3333-4444', '예약완료', 0, CURDATE() + INTERVAL 8 DAY + INTERVAL 14 HOUR),
('user1', 1, '스탠다드', '201호', CURDATE() + INTERVAL 30 DAY, CURDATE() + INTERVAL 31 DAY, 2, 0, 89000, 0, 0, NULL, '일반결제', '신한카드 / 일시불', NULL, '홍길동', '010-1111-2222', '취소', 0, CURDATE() + INTERVAL 18 DAY + INTERVAL 14 HOUR);

INSERT INTO review (resId, userId, roomId, roomType, rating, content, regDate) VALUES
(1, 'user3', 8, '로열 스위트', 5, '최상층 바다 전망은 정말 잊을 수 없을 것 같아요.', CURDATE() - INTERVAL 137 DAY + INTERVAL 11 HOUR),
(2, 'user4', 41, '스파 스위트', 5, '객실 안 스파가 정말 힐링이었어요.', CURDATE() - INTERVAL 128 DAY + INTERVAL 11 HOUR),
(3, 'user6', 1, '스탠다드', 4, '혼자 출장 와서 묵기 딱 좋았습니다.', CURDATE() - INTERVAL 118 DAY + INTERVAL 11 HOUR),
(4, 'user3', 2, '스탠다드 트윈', 4, '트윈 침대라 친구랑 편하게 잤어요.', CURDATE() - INTERVAL 107 DAY + INTERVAL 11 HOUR),
(5, 'user7', 27, '디럭스 테라스', 5, '테라스에서 바다 보며 마시는 커피가 최고예요.', CURDATE() - INTERVAL 102 DAY + INTERVAL 11 HOUR),
(6, 'user4', 5, '패밀리', 5, '아이들이 넓은 방이라고 너무 좋아했어요. 주방도 유용했습니다.', CURDATE() - INTERVAL 97 DAY + INTERVAL 11 HOUR),
(7, 'user2', 3, '디럭스', 4, '넓고 조용해서 좋았습니다. 욕조도 만족스러웠어요.', CURDATE() - INTERVAL 92 DAY + INTERVAL 11 HOUR),
(8, 'user5', 35, '이그제큐티브 킹', 4, '출장으로 묵었는데 책상이 넓어서 일하기 좋았어요.', CURDATE() - INTERVAL 93 DAY + INTERVAL 11 HOUR),
(9, 'user6', 21, '한실 온돌', 5, '부모님이 온돌방을 정말 좋아하셨어요. 바닥이 따뜻해요.', CURDATE() - INTERVAL 87 DAY + INTERVAL 11 HOUR),
(10, 'user2', 7, '주니어 스위트', 5, '거실이 따로 있어서 호캉스 느낌 제대로 났어요.', CURDATE() - INTERVAL 82 DAY + INTERVAL 11 HOUR),
(11, 'user3', 26, '디럭스', 5, '오션뷰는 꼭 고르세요. 아침에 커튼 열자마자 바다가 보여요.', CURDATE() - INTERVAL 78 DAY + INTERVAL 11 HOUR),
(12, 'user5', 49, '로열 스위트', 5, '기념일에 묵었는데 직원분들이 세심하게 챙겨 주셨어요.', CURDATE() - INTERVAL 73 DAY + INTERVAL 11 HOUR),
(13, 'user7', 6, '스탠다드', 3, '방이 조금 작지만 깔끔하고 위치가 좋아요.', CURDATE() - INTERVAL 67 DAY + INTERVAL 11 HOUR),
(14, 'user6', 14, '패밀리', 4, '가족 여행으로 딱이에요. 세탁기가 있어서 편했어요.', CURDATE() - INTERVAL 63 DAY + INTERVAL 11 HOUR),
(15, 'user1', 3, '디럭스', 5, '객실이 깨끗하고 조식이 맛있었어요. 다음에도 이용하겠습니다.', CURDATE() - INTERVAL 57 DAY + INTERVAL 11 HOUR),
(16, 'user3', 31, '복층 로프트', 4, '복층 구조가 독특해서 아이가 신나 했어요.', CURDATE() - INTERVAL 57 DAY + INTERVAL 11 HOUR),
(17, 'user7', 45, '스파 스위트', 5, '둘만의 여행으로 완벽했어요. 스파 물도 금방 따뜻해져요.', CURDATE() - INTERVAL 55 DAY + INTERVAL 11 HOUR),
(18, 'user8', 12, '슈페리어 트리플', 4, '셋이 묵기에 침대 구성이 편했어요.', CURDATE() - INTERVAL 53 DAY + INTERVAL 11 HOUR),
(19, 'user5', 11, '스탠다드 트윈', 4, '공원 쪽이라 아침 산책하기 좋았어요.', CURDATE() - INTERVAL 48 DAY + INTERVAL 11 HOUR),
(20, 'user2', 28, '디럭스 테라스', 5, '테라스가 넓어서 저녁에 바람 쐬기 좋았어요.', CURDATE() - INTERVAL 46 DAY + INTERVAL 11 HOUR),
(21, 'user4', 19, '디럭스', 4, '시티뷰라 야경이 예뻤습니다. 가성비 좋아요.', CURDATE() - INTERVAL 42 DAY + INTERVAL 11 HOUR),
(22, 'user8', 30, '패밀리', 5, '오션뷰 패밀리 객실 강추합니다. 다음에도 여기로 올게요.', CURDATE() - INTERVAL 37 DAY + INTERVAL 11 HOUR),
(23, 'user7', 40, '주니어 스위트', 4, '스위트치고 가격이 합리적이에요.', CURDATE() - INTERVAL 33 DAY + INTERVAL 11 HOUR),
(25, 'user5', 38, '디럭스', 5, '노을 질 때 창가 자리가 최고였어요.', CURDATE() - INTERVAL 28 DAY + INTERVAL 11 HOUR),
(27, 'user8', 9, '스탠다드', 4, '조식이 생각보다 다양했어요. 가격 대비 만족합니다.', CURDATE() - INTERVAL 23 DAY + INTERVAL 11 HOUR),
(28, 'user3', 46, '스파 스위트', 4, '스파는 좋은데 욕실 환기가 조금 아쉬웠어요.', CURDATE() - INTERVAL 20 DAY + INTERVAL 11 HOUR),
(29, 'user4', 22, '한실 온돌', 4, '요가 푹신해서 잘 잤습니다.', CURDATE() - INTERVAL 18 DAY + INTERVAL 11 HOUR),
(30, 'user6', 39, '디럭스 테라스', 4, '전망은 좋은데 주말이라 조금 붐볐어요.', CURDATE() - INTERVAL 13 DAY + INTERVAL 11 HOUR),
(31, 'user8', 32, '복층 로프트', 5, '위층 침실이 아늑해요. 사진보다 실물이 더 예뻐요.', CURDATE() - INTERVAL 10 DAY + INTERVAL 11 HOUR);

-- user1 이 등록해 둔 투숙객과 카드 (결제 화면 [투숙객] · [간편결제] 시연용)
INSERT INTO guest (userId, name, phone, relation) VALUES
('user1', '홍어머니', '010-5555-6666', '가족'),
('user1', '이친구', '010-7777-8888', '친구');

INSERT INTO pay_card (userId, cardCompany, cardName, last4, isDefault) VALUES
('user1', '신한카드', '생활비 카드', '1234', 1),
('user1', '현대카드', '여행용', '5678', 0);

-- 1:1 문의 : 답변 완료 2건, 답변 대기 2건 (관리자 답변 시연용)
INSERT INTO qna (userId, title, content, answer, regDate, answerDate) VALUES
('user1', '주차 가능한가요?', '차를 가지고 가려고 하는데 주차가 가능한지 궁금합니다.', '네, 투숙객은 지하 주차장을 무료로 이용하실 수 있습니다. (1객실 1대)', CURDATE() - INTERVAL 40 DAY + INTERVAL 10 HOUR, CURDATE() - INTERVAL 40 DAY + INTERVAL 14 HOUR),
('user3', '조식 시간 문의', '조식은 몇 시까지 먹을 수 있나요?', '조식은 2층 레스토랑에서 07:00 ~ 10:00 에 드실 수 있습니다.', CURDATE() - INTERVAL 9 DAY + INTERVAL 9 HOUR, CURDATE() - INTERVAL 9 DAY + INTERVAL 13 HOUR),
('user1', '얼리 체크인 문의', '오전 11시쯤 도착 예정인데 일찍 체크인할 수 있을까요?', NULL, CURDATE() - INTERVAL 1 DAY + INTERVAL 18 HOUR, NULL),
('user7', '반려견 동반 문의', '소형견과 함께 묵을 수 있는 객실이 있나요?', NULL, CURDATE() + INTERVAL 8 HOUR, NULL);

INSERT INTO faq (category, question, answer) VALUES
('예약·결제', '예약은 어떻게 하나요?', '메인 화면에서 날짜와 인원을 고르면 묵을 수 있는 객실 유형이 나옵니다. 객실 유형을 고르고 결제 화면에서 전망·조식 옵션, 쿠폰, 결제 방법을 고르면 예약이 완료됩니다.\n호실은 고른 유형·전망의 남은 객실 중에서 자동으로 배정됩니다. 로그인한 회원만 예약할 수 있습니다.'),
('예약·결제', '예약을 취소하고 싶어요.', '체크인 날짜 전까지는 마이페이지 [내 예약 내역]에서 무료로 취소할 수 있습니다.\n체크인 당일부터는 온라인 취소가 불가능하니 호텔(031-000-0000)로 연락해 주세요.'),
('예약·결제', '어떤 결제 방법이 있나요?', '일반결제(토스페이먼츠 카드 결제창), 간편결제(마이페이지에 등록한 카드로 바로 결제), 계좌이체 중에서 고를 수 있습니다. 현장결제(체크인 시 프런트 결제)는 받지 않습니다.'),
('예약·결제', '카드를 등록해 두고 결제할 수 있나요?', '마이페이지 [결제수단]에 카드를 등록해 두면 결제 화면에서 원하는 카드를 골라 결제할 수 있습니다.'),
('예약·결제', '쿠폰은 어떻게 사용하나요?', '쿠폰은 번호를 입력하지 않는 디지털 쿠폰입니다. 마이페이지 [쿠폰함]에서 쿠폰을 받아 두면 결제 화면에서 골라 쓸 수 있습니다. 회원가입하면 10% 할인 쿠폰이 자동으로 들어오고, 예약을 취소하면 쓴 쿠폰은 다시 돌아옵니다.'),
('예약·결제', '인원이 늘면 요금이 달라지나요?', '객실마다 기준 인원이 있고, 기준 인원을 넘는 1명마다 1박 추가 요금이 붙습니다. 결제 화면에서 금액을 확인할 수 있습니다.'),
('예약·결제', '전망이나 조식에 따라 요금이 달라지나요?', '네. 결제 화면의 [객실 옵션]에서 고릅니다. 전망은 시티뷰 기본, 파크뷰 1박 +20,000원, 오션뷰 1박 +50,000원이고, 조식 포함은 1인 1박 +20,000원입니다. 객실 유형에 없는 전망이나 남은 방이 없는 전망은 고를 수 없습니다.'),
('객실', '체크인, 체크아웃 시간은 언제인가요?', '체크인은 오후 3시부터, 체크아웃은 오전 11시까지입니다. 얼리 체크인·늦은 체크인은 결제 화면 요청사항에 남겨 주세요.'),
('객실', '바다가 보이는 객실이 있나요?', '오션뷰 객실에서 서해 바다와 노을을 볼 수 있습니다. 결제 화면의 [객실 옵션]에서 전망을 [오션뷰]로 골라 주세요.'),
('객실', '객실에서 흡연할 수 있나요?', '호텔 잠잠은 전 객실 금연(비흡연) 호텔입니다. 객실과 발코니·테라스를 포함한 실내에서는 흡연할 수 없으며, 흡연은 1층 야외 지정 흡연 구역을 이용해 주세요.'),
('객실', '반려동물과 함께 묵을 수 있나요?', '죄송하지만 반려동물은 동반할 수 없습니다. 모든 객실이 반려동물 동반 불가입니다. (장애인 보조견은 예외)'),
('시설·서비스', '주차가 가능한가요?', '투숙객은 지하 주차장을 무료로 이용할 수 있습니다. (1객실 1대)'),
('시설·서비스', '조식은 어디서 먹나요?', '조식은 2층 레스토랑에서 오전 7시 ~ 10시에 드실 수 있습니다. 결제 화면의 [객실 옵션]에서 조식 포함을 고르면 1인 1박 20,000원이 더해집니다.'),
('시설·서비스', '자전거를 빌릴 수 있나요?', '프런트에서 자전거를 무료로 빌려 배곧한울공원 해안 산책로를 달릴 수 있습니다.'),
('회원', '회원 정보는 어디서 바꾸나요?', '마이페이지 [회원 정보 수정]에서 비밀번호, 이름, 연락처, 이메일을 바꿀 수 있습니다.'),
('회원', '회원 탈퇴는 어떻게 하나요?', '[회원 정보 수정] 화면 아래 [회원 탈퇴]에서 할 수 있습니다. 이용 예정인 예약이 있으면 먼저 취소해야 합니다.');

-- 영어 화면 번역 캐시 초기값 : 메뉴·버튼 같은 기본 문구는 AI 서버가 없어도 영어로 보이게 미리 넣어 둠
-- (여기 없는 문구는 영어 화면을 처음 열 때 Ollama 가 번역해서 이 테이블에 추가함)
INSERT INTO translation (ko, en) VALUES
('호텔 잠잠 - Hotel JAMJAM', 'Hotel JAMJAM'),
('객실 예약', 'Rooms'),
('객실 유형', 'Room Types'),
('오시는 길', 'Location'),
('주변 즐길거리', 'Things to Do'),
('자주 묻는 질문', 'FAQ'),
('1:1 문의', 'Contact Us'),
('AI 상담', 'AI Concierge'),
('로그인', 'Log In'),
('회원가입', 'Sign Up'),
('마이페이지', 'My Page'),
('로그아웃', 'Log Out'),
('님', ' '),
('시흥 배곧 · 바다 앞 호텔', 'Baegot, Siheung · Seaside Hotel'),
('오늘 밤은,', 'Tonight,'),
('파도 소리에 잠잠.', 'drift off to the waves.'),
('바다 보며 쉬고, 노을 보며 자는 곳. 호텔 잠잠', 'Rest by the sea, sleep with the sunset. Hotel JAMJAM'),
('체크인', 'Check-in'),
('체크아웃', 'Check-out'),
('인원', 'Guests'),
('성인 1명', '1 adult'),
('성인 2명', '2 adults'),
('성인 3명', '3 adults'),
('성인 4명', '4 adults'),
('성인 5명', '5 adults'),
('객실 검색', 'Search Rooms'),
('파도 소리와 함께', 'A place to fall into'),
('깊은 잠에 드는 곳', 'deep sleep with the waves'),
('호텔 잠잠은 서해 바다를 마주한 작은 부티크 호텔입니다. 모든 객실은 숙면을 위해 설계된 침구와 차음 설계를 갖추고 있으며, 일부 객실에서는 창밖으로 서해의 노을을 감상할 수 있습니다.', 'Hotel JAMJAM is a small boutique hotel facing the West Sea. Every room has bedding and soundproofing designed for deep sleep, and some rooms offer West Sea sunsets right outside the window.'),
('전체 객실 보기', 'View All Rooms'),
('지금 가장 인기 있는 객실', 'Most Popular Rooms'),
('전체 객실 보기 →', 'View all rooms →'),
('스탠다드', 'Standard'),
('스탠다드 트윈', 'Standard Twin'),
('디럭스', 'Deluxe'),
('디럭스 오션뷰', 'Deluxe Ocean View'),
('패밀리', 'Family'),
('펫 프렌들리', 'Pet Friendly'),
('주니어 스위트', 'Junior Suite'),
('로열 스위트', 'Royal Suite'),
('시티뷰', 'City View'),
('오션뷰', 'Ocean View'),
('파크뷰', 'Park View'),
('조식 포함', 'Breakfast included'),
('추가 옵션', 'Add-ons'),
('조식 추가', 'Add breakfast'),
('조식 인원', 'Breakfast guests'),
('2층 레스토랑 07:00~10:00 · 1인 1박', '2F restaurant 07:00–10:00 · per person per night'),
('2층 레스토랑 07:00~10:00', '2F restaurant 07:00–10:00'),
('오늘 아침 조식', 'Today''s breakfast'),
('조식 미포함 · 결제 화면에서 1인 1박 20,000원에 추가할 수 있습니다', 'No breakfast · add it on the payment page for KRW 20,000 per person per night'),
('조식은 2층 레스토랑에서 오전 7시 ~ 10시에 드실 수 있습니다. 조식 미포함 객실도 결제 화면의 [추가 옵션]에서 1인 1박 20,000원에 조식을 추가할 수 있습니다.', 'Breakfast is served at the 2nd-floor restaurant from 7 to 10 AM. If your room does not include breakfast, you can add it on the payment page under [Add-ons] for KRW 20,000 per person per night.'),
('인기', 'Popular'),
('/ 1박', '/ night'),
('반려동물', 'Pets OK'),
('창밖 풍경으로 고르는 객실', 'Choose Your Room by the View'),
('서해 바다가 창 가득 펼쳐집니다. 해 질 무렵 붉게 물드는 노을이 가장 아름답습니다.', 'The West Sea fills your window. It is most beautiful at dusk when the sky turns red.'),
('추천 시간 · 17:00 ~ 18:30 노을', 'Best time · 17:00 ~ 18:30 sunset'),
('추천 객실', 'Recommended room'),
('오션뷰 객실 모두 보기 →', 'See all ocean view rooms →'),
('배곧한울공원의 초록 산책로가 내려다보입니다. 아이, 반려동물과 함께라면 추천합니다.', 'Overlooks the green trails of Baegot Hanul Park. Great with kids and pets.'),
('추천 시간 · 07:00 ~ 09:00 아침 산책', 'Best time · 07:00 ~ 09:00 morning walk'),
('파크뷰 객실 모두 보기 →', 'See all park view rooms →'),
('배곧 신도시의 불빛이 반짝이는 야경 객실입니다. 합리적인 가격으로 머물기 좋습니다.', 'Rooms with sparkling night views of Baegot new town, at a reasonable price.'),
('추천 시간 · 20:00 이후 야경', 'Best time · after 20:00 night view'),
('시티뷰 객실 모두 보기 →', 'See all city view rooms →'),
('잠잠에서만 누리는 것', 'Only at JAMJAM'),
('오션뷰 객실', 'Ocean View Rooms'),
('서해 바다와 노을이 보이는 객실을 운영합니다. 객실 검색의 전망 필터에서 ''오션뷰''를 선택해 보세요.', 'Our rooms look out on the West Sea and its sunsets. Choose ''Ocean View'' in the view filter when searching.'),
('반려동물 동반', 'Pets Welcome'),
('펫 프렌들리 객실에서는 반려동물과 함께 머무를 수 있습니다. 펫 침대와 식기를 무료로 제공합니다.', 'Stay with your pet in our pet friendly rooms. Pet beds and bowls are provided free of charge.'),
('회원 전용 혜택', 'Member Benefits'),
('신규 회원은', 'New members get 10% off with the'),
('쿠폰으로 10% 할인을 받을 수 있습니다. 예약할 때 쿠폰 번호를 입력하세요.', 'coupon. Enter the coupon code when you book.'),
('호텔 잠잠 · 경기도 시흥시 배곧동 (가상 주소)', 'Hotel JAMJAM · Baegot-dong, Siheung-si, Gyeonggi-do (fictional address)'),
('예약 문의', 'Reservations'),
('체크인 15:00 / 체크아웃 11:00', 'Check-in 15:00 / Check-out 11:00'),
('만든 사람들', 'Made by'),
('웹프로그래밍응용 텀프로젝트', 'Applied Web Programming term project'),
('팀 잠 좀 자자', 'Team ''Let Us Sleep'''),
('이용약관', 'Terms of Service'),
('개인정보처리방침', 'Privacy Policy'),
('취소·환불 규정', 'Cancellation & Refund Policy'),
('위치기반서비스 이용약관', 'Location-Based Services Terms'),
('날짜와 인원을 선택하면 예약 가능한 객실만 보여드립니다.', 'Choose your dates and guests to see available rooms.'),
('날짜 · 인원', 'Dates · Guests'),
('예약 가능한 객실만 보기', 'Show available rooms only'),
('필터', 'Filters'),
('침대 수', 'Beds'),
('상관없음', 'Any'),
('1개 이상', '1+'),
('2개 이상', '2+'),
('3개 이상', '3+'),
('전망', 'View'),
('편의시설', 'Amenities'),
('욕조', 'Bathtub'),
('주방', 'Kitchen'),
('거실', 'Living room'),
('세탁기', 'Washer'),
('펫침대', 'Pet bed'),
('정렬', 'Sort'),
('1박 요금', 'Price per night'),
('10만 원 이하', 'Under KRW 100,000'),
('10~15만 원', 'KRW 100,000–150,000'),
('15~20만 원', 'KRW 150,000–200,000'),
('20~30만 원', 'KRW 200,000–300,000'),
('30만 원 이상', 'KRW 300,000+'),
('할인가 기준 · 인원 추가 요금 제외', 'Discounted rate · excludes extra-guest fees'),
('기본순', 'Default'),
('낮은 가격순', 'Price: low to high'),
('높은 가격순', 'Price: high to low'),
('평점 높은순', 'Top rated'),
('인기순(예약 많은 순)', 'Most booked'),
('검색', 'Search'),
('조건 초기화', 'Reset filters'),
('객실', 'Rooms:'),
('개', ' '),
('← 목록으로', '← Back to list'),
('포함', 'Included'),
('불가', 'Not allowed'),
('미포함', 'Not included'),
('동반 가능', 'Allowed'),
('합리적인 가격의 기본 객실입니다. 혼자 또는 둘이 머물기 좋습니다.', 'A reasonably priced standard room, ideal for one or two guests.'),
('싱글 침대 두 개가 있는 트윈 객실입니다.', 'A twin room with two single beds.'),
('넓은 공간과 욕조를 갖춘 객실입니다. 조식이 포함됩니다.', 'A spacious room with a bathtub. Breakfast included.'),
('창밖으로 바다가 보이는 객실입니다.', 'A room with a view of the sea.'),
('가족 단위 투숙객을 위한 넓은 객실입니다. 반려동물 동반이 가능합니다.', 'A spacious room for families. Pets are welcome.'),
('반려동물과 함께 머무를 수 있는 전용 객실입니다.', 'A room dedicated to guests traveling with pets.'),
('거실과 침실이 분리된 스위트 객실입니다.', 'A suite with a separate living room and bedroom.'),
('최상층에 위치한 최고급 객실입니다.', 'Our finest room, on the top floor.'),
('예약 현황', 'Availability'),
('체크인 날짜를 누른 뒤 체크아웃 날짜를 누르세요. 줄이 그어진 날은 이미 예약이 찬 날입니다.', 'Tap a check-in date, then a check-out date. Crossed-out dates are already booked.'),
('‹ 이전', '‹ Prev'),
('다음 ›', 'Next ›'),
('예약 가능', 'Available'),
('예약 마감', 'Booked'),
('선택한 기간', 'Selected'),
('※ 리뷰는 숙박을 마친 고객만 마이페이지에서 작성할 수 있습니다.', '※ Only guests who completed their stay can write a review from My Page.'),
('아직 작성된 리뷰가 없습니다.', 'No reviews yet.'),
('아직 리뷰가 없는 객실입니다', 'No reviews for this room yet'),
('날짜를 선택하면 예상 금액이 표시됩니다.', 'Select dates to see the estimated price.'),
('로그인 후 예약하기', 'Log in to book'),
('예약하기', 'Book Now'),
('다음 화면에서 쿠폰과 결제 방법을 선택합니다', 'Choose a coupon and payment method on the next page'),
('아래 교통편을 누르면 지금 계신 곳에서 호텔까지 카카오맵 길찾기가 열립니다.', 'Tap a transport option below to open Kakao Map directions from where you are to the hotel.'),
('호텔 잠잠', 'Hotel JAMJAM'),
('경기도 시흥시 배곧동 (가상 주소) · 대표전화 031-000-0000', 'Baegot-dong, Siheung-si, Gyeonggi-do (fictional) · Tel 031-000-0000'),
('대중교통 길찾기', 'Transit directions'),
('자동차 길찾기', 'Driving directions'),
('도보 길찾기', 'Walking directions'),
('지하철', 'Subway'),
('수인분당선', 'Suin-Bundang Line'),
('오이도역', 'Oido Station'),
('하차 → 2번 출구에서 택시 약 10분', '→ Exit 2, about 10 min by taxi'),
('4호선', 'Line 4'),
('정왕역', 'Jeongwang Station'),
('하차 → 버스 환승 약 20분', '→ transfer to a bus, about 20 min'),
('내 위치에서 대중교통 길찾기 →', 'Transit directions from my location →'),
('버스', 'Bus'),
('배곧신도시 방면 시내버스 이용 →', 'Take a city bus toward Baegot new town →'),
('배곧한울공원', 'Baegot Hanul Park'),
('정류장 하차 후 도보 5분', 'stop, then a 5 min walk'),
('(노선 정보는 예시입니다)', '(route info is an example)'),
('자가용', 'By Car'),
('서해안고속도로 / 수도권제1순환선 이용 → 배곧신도시 방면', 'Seohaean Expressway / Capital Region Ring Expressway → toward Baegot'),
('투숙객 지하 주차장 무료', 'Free underground parking for guests'),
('(1객실 1대)', '(1 car per room)'),
('내 위치에서 자동차 길찾기 →', 'Driving directions from my location →'),
('※ 브라우저가 위치 권한을 물으면 [허용]을 눌러 주세요. 거절하면 카카오맵에서 출발지를 직접 입력할 수 있습니다.', '※ Allow location access when your browser asks. If you decline, you can enter a starting point in Kakao Map.'),
('카드를 누르면 지도에서 위치를 보여드립니다. 지도의 마커를 눌러도 이름이 나옵니다.', 'Tap a card to see it on the map. Tap a marker to see its name.'),
('전체', 'All'),
('관광지', 'Sights'),
('체험', 'Activities'),
('맛집', 'Food'),
('지도를 불러오는 중입니다...', 'Loading map...'),
('차로 10분', '10 min by car'),
('오이도 빨강등대', 'Oido Red Lighthouse'),
('서해 바다와 노을을 한눈에 볼 수 있는 오이도의 대표 명소입니다.', 'Oido''s landmark, with sweeping views of the West Sea and its sunsets.'),
('도보 5분', '5 min walk'),
('바다를 따라 이어진 산책로와 해수체험장이 있는 공원입니다.', 'A park with seaside trails and a seawater pool.'),
('차로 20분', '20 min by car'),
('시흥갯골생태공원', 'Siheung Gaetgol Eco Park'),
('내만 갯골과 염전의 흔적을 볼 수 있는 생태공원입니다.', 'An eco park with tidal creeks and traces of old salt farms.'),
('여름 시즌', 'Summer season'),
('해수 체험장', 'Seawater Pool'),
('배곧한울공원의 해수풀에서 아이와 함께 물놀이를 즐길 수 있습니다.', 'Splash around with the kids in the seawater pool at Baegot Hanul Park.'),
('사전 예약', 'Reservation required'),
('갯벌 체험', 'Mudflat Experience'),
('물때에 맞춰 조개 캐기 등 갯벌 체험 프로그램에 참여할 수 있습니다.', 'Join mudflat programs such as clam digging, timed to the tides.'),
('상시', 'Year-round'),
('자전거 대여', 'Bike Rental'),
('호텔 프런트에서 자전거를 빌려 해안 산책로를 달려 보세요.', 'Borrow a bike at the front desk and ride the coastal trail.'),
('해산물', 'Seafood'),
('오이도 조개구이 거리', 'Oido Grilled Clam Street'),
('바다를 보며 조개구이와 칼국수를 즐길 수 있습니다.', 'Enjoy grilled clams and noodle soup by the sea.'),
('회', 'Raw fish'),
('월곶포구', 'Wolgot Port'),
('포구에서 바로 들어온 신선한 회를 맛볼 수 있습니다.', 'Taste fresh raw fish straight from the port.'),
('카페', 'Cafe'),
('배곧 해안 카페거리', 'Baegot Seaside Cafe Street'),
('노을이 예쁜 오션뷰 카페들이 모여 있습니다.', 'A street of ocean view cafes with lovely sunsets.'),
('궁금한 질문을 누르면 답변이 펼쳐집니다.', 'Tap a question to see the answer.'),
('예약·결제', 'Booking & Payment'),
('시설·서비스', 'Facilities & Services'),
('회원', 'Membership'),
('체크인, 체크아웃 시간은 언제인가요?', 'What are the check-in and check-out times?'),
('체크인은 오후 3시부터, 체크아웃은 오전 11시까지입니다. 얼리 체크인·늦은 체크인은 결제 화면 요청사항에 남겨 주세요.', 'Check-in is from 3 PM and check-out is by 11 AM. For early or late check-in, leave a note in the requests on the payment page.'),
('바다가 보이는 객실이 있나요?', 'Do you have rooms with a sea view?'),
('오션뷰 객실에서 서해 바다와 노을을 볼 수 있습니다. 객실 검색의 전망 필터에서 [오션뷰]를 선택해 보세요.', 'Our ocean view rooms look out on the West Sea and its sunsets. Choose [Ocean View] in the view filter when searching.'),
('반려동물과 함께 묵을 수 있나요?', 'Can I stay with my pet?'),
('반려동물 동반 가능 객실에서만 함께 머무를 수 있습니다. 객실 검색의 [반려동물 동반] 필터를 이용해 주세요.', 'Pets are allowed only in pet friendly rooms. Use the [Pets Welcome] filter when searching.'),
('주차가 가능한가요?', 'Is parking available?'),
('투숙객은 지하 주차장을 무료로 이용할 수 있습니다. (1객실 1대)', 'Guests can use the underground parking lot for free. (1 car per room)'),
('조식은 어디서 먹나요?', 'Where is breakfast served?'),
('조식 포함 객실은 2층 레스토랑에서 오전 7시 ~ 10시에 조식을 드실 수 있습니다.', 'Guests in breakfast-included rooms can have breakfast at the 2nd floor restaurant from 7 to 10 AM.'),
('자전거를 빌릴 수 있나요?', 'Can I rent a bike?'),
('프런트에서 자전거를 무료로 빌려 배곧한울공원 해안 산책로를 달릴 수 있습니다.', 'Borrow a bike for free at the front desk and ride the coastal trail of Baegot Hanul Park.'),
('예약은 어떻게 하나요?', 'How do I make a reservation?'),
('[객실 예약]에서 날짜와 인원을 고른 뒤 객실을 선택하고, 결제 화면에서 쿠폰과 결제 방법을 고르면 예약이 완료됩니다. 로그인한 회원만 예약할 수 있습니다.', 'Pick your dates and guests in [Rooms], choose a room, then select a coupon and payment method on the payment page. Only logged-in members can book.'),
('예약을 취소하고 싶어요.', 'I want to cancel my reservation.'),
('체크인 날짜 전까지는 마이페이지 [내 예약 내역]에서 무료로 취소할 수 있습니다. 체크인 당일부터는 온라인 취소가 불가능하니 호텔(031-000-0000)로 연락해 주세요.', 'You can cancel for free in My Page [My Reservations] before the check-in date. From the check-in date, online cancellation is not available, so please call the hotel (031-000-0000).'),
('어떤 결제 방법이 있나요?', 'What payment methods are available?'),
('카드결제, 계좌이체, 현장결제(체크인 시 프런트에서 결제) 중에서 고를 수 있습니다.', 'You can pay by card, bank transfer, or at the hotel (at the front desk when you check in).'),
('쿠폰은 어떻게 사용하나요?', 'How do I use a coupon?'),
('결제 화면의 쿠폰 칸에 쿠폰 번호를 넣고 [적용]을 누르면 할인 금액이 바로 계산됩니다. 쿠폰마다 사용 기간이 정해져 있습니다.', 'Enter the coupon code on the payment page and press [Apply] to see the discount. Each coupon has a valid period.'),
('인원이 늘면 요금이 달라지나요?', 'Does the price change with more guests?'),
('객실마다 기준 인원이 있고, 기준 인원을 넘는 1명마다 1박 추가 요금이 붙습니다. 객실 상세 화면에서 예상 금액을 확인할 수 있습니다.', 'Each room has a standard occupancy, and an extra fee per night applies for each guest beyond it. See the estimate on the room page.'),
('회원 정보는 어디서 바꾸나요?', 'Where can I change my account details?'),
('마이페이지 [회원 정보 수정]에서 비밀번호, 이름, 연락처, 이메일을 바꿀 수 있습니다.', 'Change your password, name, phone, and email in My Page [Edit Profile].'),
('회원 탈퇴는 어떻게 하나요?', 'How do I delete my account?'),
('[회원 정보 수정] 화면 아래 [회원 탈퇴]에서 할 수 있습니다. 이용 예정인 예약이 있으면 먼저 취소해야 합니다.', 'Use [Delete Account] at the bottom of [Edit Profile]. Upcoming reservations must be canceled first.'),
('원하는 답을 찾지 못하셨나요?', 'Didn''t find your answer?'),
('AI 상담은 바로, 1:1 문의는 호텔 직원이 직접 답변해 드립니다.', 'The AI concierge answers right away; our staff answer contact inquiries personally.'),
('아이디', 'Username'),
('비밀번호', 'Password'),
('아직 회원이 아니신가요?', 'Not a member yet?'),
('테스트 계정 : 이용자 user1 / 1234, 관리자 admin / 1234', 'Test accounts: guest user1 / 1234, admin admin / 1234'),
('중복확인', 'Check'),
('비밀번호 확인', 'Confirm password'),
('이름', 'Name'),
('전화번호', 'Phone'),
('이메일', 'Email'),
('가입하기', 'Sign Up'),
('대화 지우기', 'Clear chat'),
('안녕하세요, 호텔 잠잠 AI 상담입니다. 객실, 요금, 체크인 시간, 오시는 길 등 궁금한 점을 물어보세요.', 'Hello, this is the Hotel JAMJAM AI concierge. Ask me anything about rooms, rates, check-in times, or directions.'),
('체크인, 체크아웃 시간이 언제인가요?', 'What are the check-in and check-out times?'),
('4명이 묵을 수 있는 객실을 추천해 주세요.', 'Recommend a room for 4 people.'),
('바다가 보이는 객실은 어떤 게 있나요?', 'Which rooms have a sea view?'),
('반려동물과 함께 갈 수 있나요?', 'Can I bring my pet?'),
('궁금한 점을 입력하세요 (Enter 전송, Shift+Enter 줄바꿈)', 'Type your question (Enter to send, Shift+Enter for a new line)'),
('보내기', 'Send'),
('AI 답변은 참고용입니다. 정확한 예약 가능 여부와 금액은 객실 예약 화면에서 확인해 주세요.', 'AI answers are for reference. Check availability and prices on the Rooms page.'),
('예약 · 리뷰', 'Reservations · Reviews'),
('회원 정보 수정', 'Edit Profile'),
('내 정보', 'My Info'),
('내 예약 내역', 'My Reservations'),
('예약번호', 'No.'),
('숙박 기간', 'Stay'),
('결제 금액', 'Total'),
('결제 방법', 'Payment'),
('상태', 'Status'),
('관리', 'Actions'),
('예약 확인서 보기', 'View confirmation'),
('확인서', 'Confirmation'),
('카드결제', 'Card'),
('계좌이체', 'Bank transfer'),
('현장결제', 'Pay at hotel'),
('예약 완료', 'Confirmed'),
('예약 취소', 'Cancel'),
('이용 완료', 'Completed'),
('투숙 중', 'Staying'),
('취소', 'Canceled'),
('리뷰 쓰기', 'Write review'),
('리뷰 작성 완료', 'Reviewed'),
('내가 쓴 리뷰', 'My Reviews'),
('작성한 리뷰가 없습니다.', 'No reviews written.'),
('예약 내역이 없습니다.', 'No reservations.'),
('문의하기', 'Ask a Question'),
('제목', 'Title'),
('궁금한 점을 남겨 주시면 호텔에서 답변해 드립니다.', 'Leave your question and the hotel will reply.'),
('문의 등록', 'Submit'),
('내 문의 내역', 'My Questions'),
('답변 대기', 'Awaiting reply'),
('답변 완료', 'Answered'),
('호텔 답변', 'Hotel reply'),
('문의 내역이 없습니다.', 'No questions yet.'),
('새 비밀번호', 'New password'),
('새 비밀번호 확인', 'Confirm new password'),
('수정하기', 'Save'),
('회원 탈퇴', 'Delete Account'),
('탈퇴하면 같은 아이디로 다시 로그인할 수 없고, 회원 정보는 바로 삭제됩니다.', 'Once deleted, you cannot log in with this username again and your details are removed immediately.'),
('지난 예약 내역과 작성한 리뷰, 문의는 호텔 운영 기록으로 남습니다.', 'Past reservations, reviews, and questions remain as hotel records.'),
('이용 예정인 예약이 있으면 먼저 마이페이지에서 취소해야 탈퇴할 수 있습니다.', 'If you have upcoming reservations, cancel them in My Page first.'),
('이용 예정인 예약이', 'You have'),
('있어 탈퇴할 수 없습니다.', 'upcoming reservation(s), so the account cannot be deleted.'),
('내 예약 보러 가기', 'Go to my reservations'),
('돌아가기', 'Back'),
('탈퇴하기', 'Delete account'),
('위 내용을 확인했으며 탈퇴에 동의합니다.', 'I have read the above and agree to delete my account.'),
('← 객실로 돌아가기', '← Back to room'),
('예약 · 결제', 'Booking · Payment'),
('예약 내용과 금액을 확인하고 결제 방법을 선택해 주세요.', 'Review your booking and price, then choose how to pay.'),
('예약 내용', 'Booking Details'),
('15:00 부터', 'from 15:00'),
('11:00 까지', 'until 11:00'),
('숙박', 'Nights'),
('예약자 정보', 'Guest Information'),
('연락처', 'Phone'),
('정보가 다르면', 'If anything is wrong, update it in'),
('에서 바꿀 수 있습니다.', '.'),
('요청사항', 'Requests'),
('(선택)', '(optional)'),
('높은 층 희망', 'High floor'),
('조용한 객실 희망', 'Quiet room'),
('늦은 체크인 (21시 이후)', 'Late check-in (after 21:00)'),
('얼리 체크인 희망', 'Early check-in'),
('아기 침대 요청', 'Baby cot'),
('기념일 (케이크 문의)', 'Anniversary (cake inquiry)'),
('호텔에 전달할 내용을 적어 주세요. 요청사항은 객실 사정에 따라 제공되지 않을 수 있습니다.', 'Write anything you''d like us to know. Requests are subject to availability.'),
('카드사', 'Card issuer'),
('신한카드', 'Shinhan Card'),
('국민카드', 'KB Card'),
('삼성카드', 'Samsung Card'),
('현대카드', 'Hyundai Card'),
('롯데카드', 'Lotte Card'),
('하나카드', 'Hana Card'),
('우리카드', 'Woori Card'),
('할부', 'Installments'),
('일시불', 'Pay in full'),
('2개월', '2 months'),
('3개월', '3 months'),
('6개월', '6 months'),
('※ 수업용 모의 결제입니다. 실제 카드 결제는 이루어지지 않습니다.', '※ This is a mock payment for a class project. No real card charge is made.'),
('입금 계좌 :', 'Deposit account:'),
('잠잠은행 000-0000-0000', 'JAMJAM Bank 000-0000-0000'),
('(예금주 호텔잠잠)', '(Account holder: Hotel JAMJAM)'),
('입금자명', 'Depositor name'),
('※ 체크인 전날까지 입금해 주세요.', '※ Please transfer by the day before check-in.'),
('체크인할 때 프런트에서 카드 또는 현금으로 결제합니다.', 'Pay by card or cash at the front desk when you check in.'),
('취소 규정', 'Cancellation Policy'),
('체크인 날짜 전까지는 마이페이지에서 무료로 취소할 수 있습니다.', 'Free cancellation in My Page until the day before check-in.'),
('체크인 당일부터는 온라인 취소가 불가능하며 호텔로 문의해 주세요.', 'From the check-in date, online cancellation is not available; please contact the hotel.'),
('예약 내용과 취소 규정을 확인했으며, 결제에 동의합니다. (필수)', 'I have reviewed the booking and cancellation policy and agree to pay. (required)'),
('객실 1박 요금', 'Room rate per night'),
('총 결제 금액', 'Total'),
('쿠폰 번호', 'Coupon code'),
('적용', 'Apply'),
('쿠폰 적용 취소', 'Remove coupon'),
('인원 추가 (1명)', 'Extra guest (1)'),
('인원 추가 (2명)', 'Extra guests (2)'),
('인원 추가 (3명)', 'Extra guests (3)'),
('예약 확인서', 'Reservation Confirmation'),
('예약자', 'Guest'),
('예약이 완료되었습니다', 'Your reservation is confirmed'),
('파도 소리와 함께 기다리고 있겠습니다.', 'We''ll be waiting for you with the sound of the waves.'),
('호텔 잠잠 · 경기도 시흥시 배곧동 (가상 주소) · 031-000-0000', 'Hotel JAMJAM · Baegot-dong, Siheung-si, Gyeonggi-do (fictional) · 031-000-0000'),
('체크인 날짜 전까지 마이페이지에서 무료로 취소할 수 있습니다.', 'Free cancellation in My Page until the check-in date.'),
('마이페이지에서 보기', 'View in My Page'),
('인쇄', 'Print'),
('없음', 'None'),
('평점', 'Rating'),
('★★★★★ (5점) 아주 좋아요', '★★★★★ (5) Excellent'),
('★★★★☆ (4점) 좋아요', '★★★★☆ (4) Good'),
('★★★☆☆ (3점) 보통이에요', '★★★☆☆ (3) Average'),
('★★☆☆☆ (2점) 별로예요', '★★☆☆☆ (2) Poor'),
('★☆☆☆☆ (1점) 실망이에요', '★☆☆☆☆ (1) Disappointing'),
('후기', 'Review'),
('숙박은 어떠셨나요?', 'How was your stay?'),
('리뷰 등록', 'Submit review'),
('조건에 맞는 객실이 없습니다. 날짜나 필터를 바꿔 보세요.', 'No rooms match. Try different dates or filters.'),
('예약 가능한', 'available'),
('기준', 'for'),
('· 이미 예약된 객실은 SOLD OUT 으로 표시됩니다', '· Booked rooms are marked SOLD OUT'),
('체크인 날짜를 누른 뒤', 'Tap check-in'),
('객실이 깨끗하고 조식이 맛있었어요. 다음에도 이용하겠습니다.', 'The room was clean and breakfast was delicious. I''ll stay again.'),
('넓고 조용해서 좋았습니다. 욕조도 만족스러웠어요.', 'Spacious and quiet. I loved the bathtub too.'),
('기준 객실', '· Rooms:'),
('결제수단', 'Payment Methods'),
('결제수단 관리', 'Payment Methods'),
('카드 등록', 'Add a Card'),
('카드를 등록해 두면 결제 화면에서 골라 바로 결제할 수 있습니다. (최대 5장)', 'Save a card and pick it at checkout. (up to 5)'),
('카드번호 끝 4자리', 'Last 4 digits'),
('별칭 (선택)', 'Nickname (optional)'),
('※ 수업용 모의 결제라서 카드번호 전체, 유효기간, CVC 는 받지 않습니다.', '※ This is a mock payment for a class project. We never ask for the full card number, expiry date or CVC.'),
('등록한 카드', 'Saved Cards'),
('카드', 'Card'),
('별칭', 'Nickname'),
('기본 카드', 'Default card'),
('기본', 'Default'),
('기본으로 지정', 'Set as default'),
('등록한 카드가 없습니다.', 'No saved cards.'),
('등록 카드', 'Saved card'),
('다른 카드', 'Another card'),
('카드 번호', 'Card number'),
('마이페이지 > 결제수단', 'My Page > Payment Methods'),
('카드를 등록해 두고 결제할 수 있나요?', 'Can I save a card and pay with it?'),
('마이페이지 [결제수단]에 카드를 등록해 두면 결제 화면에서 원하는 카드를 골라 결제할 수 있습니다.', 'Yes. Save a card in My Page [Payment Methods], then choose the card you want at checkout.'),
('탈퇴하면 같은 아이디로 다시 로그인할 수 없고, 회원 정보와 등록한 투숙객·결제수단은 바로 삭제됩니다.', 'Once you leave, you cannot log in with the same ID, and your account details, saved guests and payment methods are deleted immediately.'),
('투숙객', 'Guests'),
('투숙객 관리', 'Guest List'),
('투숙객 등록', 'Add a Guest'),
('투숙객 정보', 'Guest Details'),
('본인', 'Myself'),
('직접 입력', 'Enter manually'),
('투숙객 이름', 'Guest name'),
('투숙객 연락처', 'Guest phone'),
('이 투숙객을 마이페이지에 저장해서 다음에도 불러오기', 'Save this guest to My Page for next time'),
('투숙객 목록은', 'Manage your guest list in'),
('마이페이지 > 투숙객', 'My Page > Guests'),
('에서 관리합니다.', '.'),
('자주 함께 묵는 분을 등록해 두면 예약할 때 골라서 바로 불러올 수 있습니다. (최대 10명)', 'Save people you often travel with and pick them when you book. (up to 10)'),
('연락처 010-0000-0000', 'Phone 010-0000-0000'),
('가족', 'Family'),
('배우자', 'Spouse'),
('친구', 'Friend'),
('동료', 'Colleague'),
('기타', 'Other'),
('등록', 'Add'),
('등록한 투숙객이 없습니다.', 'No saved guests.'),
('삭제', 'Delete'),
('관계', 'Relation'),
('쿠폰함', 'My Coupons'),
('내 쿠폰', 'My Coupons'),
('쿠폰 받기', 'Get Coupons'),
('받기', 'Get'),
('사용 가능', 'Available'),
('사용 완료', 'Used'),
('기간 만료', 'Expired'),
('사용 기간 전', 'Not yet valid'),
('가진 쿠폰이 없습니다.', 'You have no coupons.'),
('지금 받을 수 있는 쿠폰이 없습니다.', 'No coupons available right now.'),
('결제 화면에서 쓸 쿠폰을 고르면 할인됩니다. 예약을 취소하면 쓴 쿠폰은 다시 돌아옵니다.', 'Pick a coupon on the payment page to get a discount. If you cancel a booking, the coupon comes back.'),
('쿠폰 사용 안 함', 'No coupon'),
('쿠폰함에서 쿠폰 받기 →', 'Get coupons in My Coupons →'),
('회원가입하면 10% 할인 쿠폰이 쿠폰함에 바로 들어옵니다. 쿠폰 번호 입력 없이 결제 화면에서 골라 쓰세요.', 'Sign up and a 10% coupon lands in your coupon box right away. Just pick it on the payment page, no code needed.'),
('쿠폰은 번호를 입력하지 않는 디지털 쿠폰입니다. 마이페이지 [쿠폰함]에서 쿠폰을 받아 두면 결제 화면에서 골라 쓸 수 있습니다. 회원가입하면 10% 할인 쿠폰이 자동으로 들어오고, 예약을 취소하면 쓴 쿠폰은 다시 돌아옵니다.', 'Coupons are digital, with no code to type. Get coupons in My Page [My Coupons] and pick one on the payment page. A 10% coupon is added automatically when you sign up, and a used coupon is returned if you cancel the booking.'),
('신규 회원 10% 할인', 'New member 10% off'),
('겨울 시즌 20% 할인', 'Winter season 20% off'),
('오션뷰 기념 15% 할인', 'Ocean view 15% off'),
('감사 쿠폰 5% 할인', 'Thank-you 5% off'),
('슈페리어 트리플', 'Superior Triple'),
('펫 패밀리', 'Pet Family'),
('한실 온돌', 'Korean Ondol Room'),
('디럭스 테라스', 'Deluxe Terrace'),
('복층 로프트', 'Duplex Loft'),
('이그제큐티브 킹', 'Executive King'),
('스파 스위트', 'Spa Suite'),
('테라스', 'Terrace'),
('스파욕조', 'Spa bath'),
('온돌', 'Ondol'),
('복층', 'Duplex'),
('안마의자', 'Massage chair'),
('빔프로젝터', 'Projector'),
('온돌 (요)', 'Ondol (floor bedding)'),
('조식 미포함', 'No breakfast'),
('더블 침대와 싱글 침대가 있어 세 명이 함께 머물기 좋은 객실입니다.', 'A room with a double and a single bed, ideal for three guests.'),
('반려동물 샤워실이 있어 가족과 반려동물이 함께 머물기 좋은 객실입니다.', 'A room with a pet shower, great for families traveling with pets.'),
('침대 대신 따뜻한 온돌 바닥에 요를 깔아 드리는 한옥 감성 객실입니다.', 'A hanok-style room where we lay bedding on a warm ondol floor instead of beds.'),
('바다를 바라보는 개인 테라스가 딸린 객실입니다.', 'A room with a private terrace facing the sea.'),
('아래층 거실과 위층 침실로 나뉜 복층 객실입니다. 빔프로젝터로 영화를 볼 수 있습니다.', 'A duplex with a living room downstairs and a bedroom upstairs. Watch movies on the projector.'),
('킹 사이즈 침대와 안마의자를 갖춘 고층 비즈니스 객실입니다.', 'A high-floor business room with a king-size bed and a massage chair.'),
('바다가 보이는 스파 욕조가 있는 커플 전용 스위트입니다.', 'A suite for couples with a spa bath overlooking the sea.'),
('예약 가능한 객실', '· Available rooms:'),
('카카오 지도를 불러오지 못했습니다. 인터넷 연결이나 지도 키 설정을 확인하세요.', 'Could not load the Kakao map. Check your internet connection or the map key.');
