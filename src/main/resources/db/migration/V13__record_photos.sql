-- 영수증 사진. 정비·주유·지출 중 한 기록에 붙고, 그 기록이 지워지면 함께 지워짐(ON DELETE CASCADE)
-- vehicle_id 는 소유 확인·차량별 목록용. 차량은 기록을 다 지운 뒤에 지워지므로 연쇄 삭제가 필요 없음
CREATE TABLE record_photos (
  id bigint(20) NOT NULL AUTO_INCREMENT,
  created_at datetime(6) NOT NULL,
  updated_at datetime(6) NOT NULL,
  public_id varchar(12) CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL,
  vehicle_id bigint(20) NOT NULL,
  maintenance_record_id bigint(20) DEFAULT NULL,
  fuel_record_id bigint(20) DEFAULT NULL,
  expense_id bigint(20) DEFAULT NULL,
  content mediumblob NOT NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uk_record_photos_public_id (public_id),
  KEY fk_record_photos_vehicle (vehicle_id),
  KEY fk_record_photos_maintenance_record (maintenance_record_id),
  KEY fk_record_photos_fuel_record (fuel_record_id),
  KEY fk_record_photos_expense (expense_id),
  CONSTRAINT fk_record_photos_vehicle FOREIGN KEY (vehicle_id) REFERENCES vehicles (id),
  CONSTRAINT fk_record_photos_maintenance_record FOREIGN KEY (maintenance_record_id)
    REFERENCES maintenance_records (id) ON DELETE CASCADE,
  CONSTRAINT fk_record_photos_fuel_record FOREIGN KEY (fuel_record_id)
    REFERENCES fuel_records (id) ON DELETE CASCADE,
  CONSTRAINT fk_record_photos_expense FOREIGN KEY (expense_id)
    REFERENCES expenses (id) ON DELETE CASCADE,
  CONSTRAINT ck_record_photos_one_record CHECK (
    (maintenance_record_id IS NOT NULL) + (fuel_record_id IS NOT NULL) + (expense_id IS NOT NULL) = 1)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
