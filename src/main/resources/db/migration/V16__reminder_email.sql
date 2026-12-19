-- 주 1회 정비 알림 메일. 기본은 끔
-- reminder_token 은 메일의 수신 거부 링크(알림을 끄는 일만 함), reminder_sent_on 은 같은 주에 두 번 보내지 않으려는 표시
ALTER TABLE users
  ADD COLUMN reminder_email BIT(1) NOT NULL DEFAULT b'0',
  ADD COLUMN reminder_token VARCHAR(43) DEFAULT NULL,
  ADD COLUMN reminder_sent_on DATE DEFAULT NULL,
  ADD CONSTRAINT uk_users_reminder_token UNIQUE (reminder_token);
