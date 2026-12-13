-- 가입 확인 링크. 링크를 눌러야 계정이 생김(비밀번호는 링크를 연 사람이 정함)
-- 사용자 행이 아직 없어 주소로 묶음. 재발급 때 같은 주소의 옛 토큰을 지우는 DELETE 용 인덱스
CREATE TABLE signup_tokens (
  id bigint(20) NOT NULL AUTO_INCREMENT,
  created_at datetime(6) NOT NULL,
  updated_at datetime(6) NOT NULL,
  email varchar(100) NOT NULL,
  token_hash varchar(64) NOT NULL,
  expires_at datetime(6) NOT NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uk_signup_tokens_token_hash (token_hash),
  KEY idx_signup_tokens_email (email),
  KEY idx_signup_tokens_expires_at (expires_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
