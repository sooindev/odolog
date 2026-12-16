-- 사용자가 만든 정비 종류(이름 + 권장 주기). 정비 기록은 type OTHER + custom_type_id 로 가리킴
CREATE TABLE custom_service_types (
  id bigint(20) NOT NULL AUTO_INCREMENT,
  created_at datetime(6) NOT NULL,
  updated_at datetime(6) NOT NULL,
  public_id varchar(12) CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL,
  user_id bigint(20) NOT NULL,
  name varchar(50) NOT NULL,
  interval_km int(11) DEFAULT NULL,
  interval_months int(11) DEFAULT NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uk_custom_service_types_public_id (public_id),
  UNIQUE KEY uk_custom_service_types_user_name (user_id, name),
  CONSTRAINT fk_custom_service_types_user FOREIGN KEY (user_id) REFERENCES users (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

ALTER TABLE maintenance_records
  ADD COLUMN custom_type_id bigint(20) DEFAULT NULL,
  ADD KEY fk_maintenance_records_custom_type (custom_type_id),
  ADD CONSTRAINT fk_maintenance_records_custom_type FOREIGN KEY (custom_type_id) REFERENCES custom_service_types (id);
