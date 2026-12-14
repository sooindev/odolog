-- 정비·주유 밖의 차량 지출(보험·세금·주차·통행료 등). 금액은 필수, 통화는 기록마다
CREATE TABLE expenses (
  id bigint(20) NOT NULL AUTO_INCREMENT,
  created_at datetime(6) NOT NULL,
  updated_at datetime(6) NOT NULL,
  public_id varchar(12) CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL,
  vehicle_id bigint(20) NOT NULL,
  category varchar(20) NOT NULL,
  amount int(11) NOT NULL,
  currency varchar(3) NOT NULL,
  expense_date date NOT NULL,
  memo varchar(255) DEFAULT NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uk_expenses_public_id (public_id),
  KEY fk_expenses_vehicle (vehicle_id),
  CONSTRAINT fk_expenses_vehicle FOREIGN KEY (vehicle_id) REFERENCES vehicles (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
