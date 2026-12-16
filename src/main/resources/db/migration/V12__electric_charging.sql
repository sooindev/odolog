-- 차량의 동력. 기존 차량은 전부 연료(지금까지의 기록과 같은 뜻)
ALTER TABLE vehicles ADD COLUMN powertrain varchar(20) NOT NULL DEFAULT 'COMBUSTION';

-- 기록의 에너지와 충전량. 기존 기록은 전부 주유
-- 충전량은 주유량과 칸을 나눔. 한 칸에 두면 같은 숫자가 L 인지 kWh 인지 기록마다 달라짐
ALTER TABLE fuel_records
    ADD COLUMN energy varchar(10) NOT NULL DEFAULT 'FUEL',
    ADD COLUMN kwh decimal(6,2) DEFAULT NULL;
