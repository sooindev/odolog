-- 차체 색. 모르면 NULL(화면은 모노톤 그대로)
ALTER TABLE vehicles ADD COLUMN color varchar(10) DEFAULT NULL;
