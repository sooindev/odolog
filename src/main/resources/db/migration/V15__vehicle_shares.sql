-- 차량 공유. 함께 쓰는 사람과 아직 수락하지 않은 초대
-- 차량·사용자가 지워지면 DB 가 함께 지움(ON DELETE CASCADE). 차량 삭제·탈퇴가 공유를 몰라도 되게
CREATE TABLE vehicle_members (
  id bigint(20) NOT NULL AUTO_INCREMENT,
  created_at datetime(6) NOT NULL,
  updated_at datetime(6) NOT NULL,
  public_id varchar(12) CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL,
  vehicle_id bigint(20) NOT NULL,
  user_id bigint(20) NOT NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uk_vehicle_members_public_id (public_id),
  UNIQUE KEY uk_vehicle_members_vehicle_user (vehicle_id, user_id),
  KEY fk_vehicle_members_user (user_id),
  CONSTRAINT fk_vehicle_members_vehicle FOREIGN KEY (vehicle_id) REFERENCES vehicles (id) ON DELETE CASCADE,
  CONSTRAINT fk_vehicle_members_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE vehicle_invitations (
  id bigint(20) NOT NULL AUTO_INCREMENT,
  created_at datetime(6) NOT NULL,
  updated_at datetime(6) NOT NULL,
  public_id varchar(12) CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL,
  vehicle_id bigint(20) NOT NULL,
  email varchar(100) NOT NULL,
  token_hash varchar(64) NOT NULL,
  expires_at datetime(6) NOT NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uk_vehicle_invitations_public_id (public_id),
  UNIQUE KEY uk_vehicle_invitations_token_hash (token_hash),
  UNIQUE KEY uk_vehicle_invitations_vehicle_email (vehicle_id, email),
  KEY idx_vehicle_invitations_expires_at (expires_at),
  CONSTRAINT fk_vehicle_invitations_vehicle FOREIGN KEY (vehicle_id) REFERENCES vehicles (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
