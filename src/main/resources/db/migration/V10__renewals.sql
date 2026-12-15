-- 날짜로 돌아오는 일(정기검사·보험 만기·자동차세·기타). 했음을 누르면 마감일이 반복 개월만큼 넘어감
CREATE TABLE renewals (
  id bigint(20) NOT NULL AUTO_INCREMENT,
  created_at datetime(6) NOT NULL,
  updated_at datetime(6) NOT NULL,
  public_id varchar(12) CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL,
  vehicle_id bigint(20) NOT NULL,
  kind varchar(20) NOT NULL,
  name varchar(50) DEFAULT NULL,
  due_date date NOT NULL,
  repeat_months int(11) DEFAULT NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uk_renewals_public_id (public_id),
  KEY fk_renewals_vehicle (vehicle_id),
  CONSTRAINT fk_renewals_vehicle FOREIGN KEY (vehicle_id) REFERENCES vehicles (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
