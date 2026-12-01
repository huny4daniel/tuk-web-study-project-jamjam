-- =========================================================
--  어린이 인원 기능용 스크립트 (이미 쓰고 있는 hotel DB 에 한 번 실행)
--  HeidiSQL 에서 열고 전체 실행(F9). 기존 데이터는 지우지 않으며 여러 번 실행해도 됩니다.
--  db/hotel.sql 로 처음부터 새로 만들 때는 실행하지 않아도 됩니다.
-- =========================================================
SET NAMES utf8mb4;
USE hotel;

-- 예약에 어린이 수 컬럼 (guests 는 성인 + 어린이 총 인원 그대로, 이미 있으면 건너뜀)
SET @has := (SELECT COUNT(*) FROM information_schema.columns
             WHERE table_schema = 'hotel' AND table_name = 'reservation' AND column_name = 'children');
SET @sql := IF(@has = 0,
	'ALTER TABLE reservation ADD COLUMN children INT NOT NULL DEFAULT 0 AFTER guests',
	'SELECT 1');
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

