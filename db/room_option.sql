-- =========================================================
--  객실 유형 예약 방식으로 바꾸는 스크립트 (이미 쓰고 있는 hotel DB 에 한 번 실행)
--  HeidiSQL 에서 열고 전체 실행(F9). 여러 번 실행해도 됩니다.
--  db/hotel.sql 로 처음부터 새로 만들 때는 실행하지 않아도 됩니다.
--
--  바뀌는 것
--    1) room 테이블에서 breakfast(조식), pet(반려동물) 컬럼 삭제 → 조식은 결제 화면의 예약 옵션
--       (지우기 전에, 조식 포함 객실이던 기존 예약은 조식 인원 = 투숙 인원으로 옮겨 둠)
--    2) 펫 프렌들리 → 스탠다드, 펫 패밀리 → 패밀리, 디럭스 오션뷰 → 디럭스
--    3) 같은 유형의 객실은 크기·요금·인원·편의시설·설명을 모두 같게 (전망만 다름)
--    3-1) 디럭스만 전망(시티뷰·파크뷰·오션뷰)을 골고루 나눔, 다른 유형은 원래 전망
--    4) 자주 묻는 질문 : 결제 방법(현장결제 제거), 반려동물 불가, 비흡연, 전망·조식 요금 안내
-- =========================================================
SET NAMES utf8mb4;
USE hotel;

-- 1) 조식 포함 객실이던 예약 → 조식 인원으로 옮기기 (breakfast 컬럼이 남아 있을 때만)
SET @has := (SELECT COUNT(*) FROM information_schema.columns
             WHERE table_schema = 'hotel' AND table_name = 'room' AND column_name = 'breakfast');
SET @sql := IF(@has = 1,
	'UPDATE reservation res JOIN room ON room.roomId = res.roomId SET res.breakfastCount = res.guests, res.breakfastPrice = res.guests * 20000 * DATEDIFF(res.checkOut, res.checkIn) WHERE room.breakfast = 1 AND res.breakfastCount = 0',
	'SELECT 1');
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- breakfast, pet 컬럼 삭제 (있을 때만)
SET @sql := IF(@has = 1, 'ALTER TABLE room DROP COLUMN breakfast', 'SELECT 1');
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @has := (SELECT COUNT(*) FROM information_schema.columns
             WHERE table_schema = 'hotel' AND table_name = 'room' AND column_name = 'pet');
SET @sql := IF(@has = 1, 'ALTER TABLE room DROP COLUMN pet', 'SELECT 1');
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- 2) 반려동물 객실 유형 없애기 (지난 예약에 저장된 유형 이름도 같이)
UPDATE room SET roomType = '스탠다드' WHERE roomType = '펫 프렌들리';
UPDATE room SET roomType = '패밀리' WHERE roomType = '펫 패밀리';
UPDATE reservation SET roomType = '스탠다드' WHERE roomType = '펫 프렌들리';
UPDATE reservation SET roomType = '패밀리' WHERE roomType = '펫 패밀리';
UPDATE review SET roomType = '스탠다드' WHERE roomType = '펫 프렌들리';
UPDATE review SET roomType = '패밀리' WHERE roomType = '펫 패밀리';
UPDATE room SET roomType = '디럭스' WHERE roomType = '디럭스 오션뷰';
UPDATE reservation SET roomType = '디럭스' WHERE roomType = '디럭스 오션뷰';
UPDATE review SET roomType = '디럭스' WHERE roomType = '디럭스 오션뷰';

-- 3) 유형별 정보 통일 (크기, 정가, 할인율, 최대 인원, 기준 인원, 1인 추가 요금, 침대 수, 편의시설, 설명)
UPDATE room SET roomSize = 8,  price = 89000,  discountRate = 0,  capacity = 2, baseGuests = 2, extraPrice = 20000, bedCount = 1, amenities = 'WiFi,TV,냉장고', description = '합리적인 가격의 기본 객실입니다. 혼자 또는 둘이 머물기 좋습니다.' WHERE roomType = '스탠다드';
UPDATE room SET roomSize = 9,  price = 99000,  discountRate = 10, capacity = 2, baseGuests = 2, extraPrice = 20000, bedCount = 2, amenities = 'WiFi,TV,냉장고', description = '싱글 침대 두 개가 있는 트윈 객실입니다.' WHERE roomType = '스탠다드 트윈';
UPDATE room SET roomSize = 11, price = 121000, discountRate = 0,  capacity = 3, baseGuests = 3, extraPrice = 20000, bedCount = 2, amenities = 'WiFi,TV,냉장고', description = '더블 침대와 싱글 침대가 있어 세 명이 함께 머물기 좋은 객실입니다.' WHERE roomType = '슈페리어 트리플';
UPDATE room SET roomSize = 12, price = 139000, discountRate = 0,  capacity = 3, baseGuests = 2, extraPrice = 20000, bedCount = 1, amenities = 'WiFi,TV,욕조', description = '넓은 공간과 욕조를 갖춘 객실입니다.' WHERE roomType = '디럭스';
UPDATE room SET roomSize = 15, price = 179000, discountRate = 10, capacity = 3, baseGuests = 2, extraPrice = 30000, bedCount = 1, amenities = 'WiFi,TV,욕조,테라스', description = '바다를 바라보는 개인 테라스가 딸린 객실입니다.' WHERE roomType = '디럭스 테라스';
UPDATE room SET roomSize = 15, price = 239000, discountRate = 15, capacity = 2, baseGuests = 2, extraPrice = 0,     bedCount = 1, amenities = 'WiFi,TV,욕조,킹베드,안마의자', description = '킹 사이즈 침대와 안마의자를 갖춘 고층 비즈니스 객실입니다.' WHERE roomType = '이그제큐티브 킹';
UPDATE room SET roomSize = 18, price = 199000, discountRate = 10, capacity = 5, baseGuests = 3, extraPrice = 30000, bedCount = 3, amenities = 'WiFi,TV,주방,세탁기', description = '가족 단위 투숙객을 위한 넓은 객실입니다.' WHERE roomType = '패밀리';
UPDATE room SET roomSize = 14, price = 163000, discountRate = 10, capacity = 4, baseGuests = 2, extraPrice = 20000, bedCount = 0, amenities = 'WiFi,TV,온돌,다도세트', description = '침대 대신 따뜻한 온돌 바닥에 요를 깔아 드리는 한옥 감성 객실입니다.' WHERE roomType = '한실 온돌';
UPDATE room SET roomSize = 16, price = 197000, discountRate = 5,  capacity = 4, baseGuests = 2, extraPrice = 25000, bedCount = 2, amenities = 'WiFi,TV,복층,거실,빔프로젝터', description = '아래층 거실과 위층 침실로 나뉜 복층 객실입니다. 빔프로젝터로 영화를 볼 수 있습니다.' WHERE roomType = '복층 로프트';
UPDATE room SET roomSize = 20, price = 239000, discountRate = 10, capacity = 4, baseGuests = 2, extraPrice = 30000, bedCount = 2, amenities = 'WiFi,TV,욕조,거실', description = '거실과 침실이 분리된 스위트 객실입니다.' WHERE roomType = '주니어 스위트';
UPDATE room SET roomSize = 22, price = 319000, discountRate = 10, capacity = 2, baseGuests = 2, extraPrice = 0,     bedCount = 1, amenities = 'WiFi,TV,스파욕조,거실,테라스', description = '바다가 보이는 스파 욕조가 있는 커플 전용 스위트입니다.' WHERE roomType = '스파 스위트';
UPDATE room SET roomSize = 35, price = 429000, discountRate = 0,  capacity = 4, baseGuests = 2, extraPrice = 50000, bedCount = 2, amenities = 'WiFi,TV,욕조,거실,주방', description = '최상층에 위치한 최고급 객실입니다.' WHERE roomType = '로열 스위트';

-- 3-1) 전망
--   디럭스 : 호실 번호 순으로 시티뷰 → 파크뷰 → 오션뷰 를 차례로 돌려 가며 배정 (디럭스 오션뷰를 합쳐서 전망을 골고루)
--   다른 유형 : 원래 전망 그대로 (이 스크립트의 예전 버전을 실행해 바뀌었으면 되돌림)
UPDATE room r JOIN (SELECT roomId, ROW_NUMBER() OVER (ORDER BY LENGTH(roomNo), roomNo) AS rn FROM room WHERE roomType = '디럭스') x ON x.roomId = r.roomId
SET r.viewType = ELT(MOD(x.rn - 1, 3) + 1, '시티뷰', '파크뷰', '오션뷰');

UPDATE room SET viewType = CASE roomNo
	WHEN '1001호' THEN '오션뷰'
	WHEN '1002호' THEN '오션뷰'
	WHEN '1003호' THEN '오션뷰'
	WHEN '201호' THEN '시티뷰'
	WHEN '202호' THEN '파크뷰'
	WHEN '203호' THEN '시티뷰'
	WHEN '204호' THEN '파크뷰'
	WHEN '205호' THEN '파크뷰'
	WHEN '206호' THEN '파크뷰'
	WHEN '301호' THEN '파크뷰'
	WHEN '302호' THEN '파크뷰'
	WHEN '303호' THEN '파크뷰'
	WHEN '304호' THEN '파크뷰'
	WHEN '305호' THEN '시티뷰'
	WHEN '306호' THEN '파크뷰'
	WHEN '307호' THEN '파크뷰'
	WHEN '403호' THEN '파크뷰'
	WHEN '404호' THEN '시티뷰'
	WHEN '405호' THEN '시티뷰'
	WHEN '406호' THEN '시티뷰'
	WHEN '505호' THEN '오션뷰'
	WHEN '506호' THEN '오션뷰'
	WHEN '601호' THEN '파크뷰'
	WHEN '602호' THEN '파크뷰'
	WHEN '603호' THEN '오션뷰'
	WHEN '604호' THEN '시티뷰'
	WHEN '605호' THEN '파크뷰'
	WHEN '702호' THEN '시티뷰'
	WHEN '703호' THEN '시티뷰'
	WHEN '704호' THEN '파크뷰'
	WHEN '706호' THEN '오션뷰'
	WHEN '801호' THEN '오션뷰'
	WHEN '802호' THEN '오션뷰'
	WHEN '803호' THEN '오션뷰'
	WHEN '805호' THEN '시티뷰'
	WHEN '901호' THEN '오션뷰'
	WHEN '902호' THEN '오션뷰'
	WHEN '903호' THEN '오션뷰'
	WHEN '905호' THEN '오션뷰'
	ELSE viewType END
WHERE roomType <> '디럭스';

-- 4) 자주 묻는 질문
UPDATE faq SET answer = '메인 화면에서 날짜와 인원을 고르면 묵을 수 있는 객실 유형이 나옵니다. 객실 유형을 고르고 결제 화면에서 전망·조식 옵션, 쿠폰, 결제 방법을 고르면 예약이 완료됩니다.\n호실은 고른 유형·전망의 남은 객실 중에서 자동으로 배정됩니다. 로그인한 회원만 예약할 수 있습니다.'
WHERE question = '예약은 어떻게 하나요?';
UPDATE faq SET answer = '카드결제와 계좌이체 중에서 고를 수 있습니다. 현장결제(체크인 시 프런트 결제)는 받지 않습니다.'
WHERE question = '어떤 결제 방법이 있나요?';
UPDATE faq SET answer = '객실마다 기준 인원이 있고, 기준 인원을 넘는 1명마다 1박 추가 요금이 붙습니다. 결제 화면에서 금액을 확인할 수 있습니다.'
WHERE question = '인원이 늘면 요금이 달라지나요?';
UPDATE faq SET answer = '오션뷰 객실에서 서해 바다와 노을을 볼 수 있습니다. 결제 화면의 [객실 옵션]에서 전망을 [오션뷰]로 골라 주세요.'
WHERE question = '바다가 보이는 객실이 있나요?';
UPDATE faq SET answer = '죄송하지만 반려동물은 동반할 수 없습니다. 모든 객실이 반려동물 동반 불가입니다. (장애인 보조견은 예외)'
WHERE question = '반려동물과 함께 묵을 수 있나요?';
UPDATE faq SET answer = '조식은 2층 레스토랑에서 오전 7시 ~ 10시에 드실 수 있습니다. 결제 화면의 [객실 옵션]에서 조식 포함을 고르면 1인 1박 20,000원이 더해집니다.'
WHERE question = '조식은 어디서 먹나요?';

INSERT INTO faq (category, question, answer)
SELECT '객실', '객실에서 흡연할 수 있나요?', '호텔 잠잠은 전 객실 금연(비흡연) 호텔입니다. 객실과 발코니·테라스를 포함한 실내에서는 흡연할 수 없으며, 흡연은 1층 야외 지정 흡연 구역을 이용해 주세요.'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM faq WHERE question = '객실에서 흡연할 수 있나요?');

INSERT INTO faq (category, question, answer)
SELECT '예약·결제', '전망이나 조식에 따라 요금이 달라지나요?', '네. 결제 화면의 [객실 옵션]에서 고릅니다. 전망은 시티뷰 기본, 파크뷰 1박 +20,000원, 오션뷰 1박 +50,000원이고, 조식 포함은 1인 1박 +20,000원입니다. 객실 유형에 없는 전망이나 남은 방이 없는 전망은 고를 수 없습니다.'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM faq WHERE question = '전망이나 조식에 따라 요금이 달라지나요?');

-- 전망 요금 안내 (예전 버전을 실행해 이미 들어 있으면 요금 글자만 새로)
UPDATE faq SET answer = '네. 결제 화면의 [객실 옵션]에서 고릅니다. 전망은 시티뷰 기본, 파크뷰 1박 +20,000원, 오션뷰 1박 +50,000원이고, 조식 포함은 1인 1박 +20,000원입니다. 객실 유형에 없는 전망이나 남은 방이 없는 전망은 고를 수 없습니다.'
WHERE question = '전망이나 조식에 따라 요금이 달라지나요?';
