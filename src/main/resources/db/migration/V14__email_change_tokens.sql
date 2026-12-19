-- 이메일 주소 변경 링크. 현재 비밀번호를 확인한 뒤 새 주소로 보내고, 그 링크를 열어야 주소가 바뀜
-- 사용자당 하나(재발급 때 옛 토큰 삭제). 쓰면 행을 지우므로 used_at 이 없음
CREATE TABLE email_change_tokens (
  id bigint(20) NOT NULL AUTO_INCREMENT,
  created_at datetime(6) NOT NULL,
  updated_at datetime(6) NOT NULL,
  user_id bigint(20) NOT NULL,
  new_email varchar(100) NOT NULL,
  token_hash varchar(64) NOT NULL,
  expires_at datetime(6) NOT NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uk_email_change_tokens_token_hash (token_hash),
  KEY fk_email_change_tokens_user (user_id),
  KEY idx_email_change_tokens_expires_at (expires_at),
  CONSTRAINT fk_email_change_tokens_user FOREIGN KEY (user_id) REFERENCES users (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
