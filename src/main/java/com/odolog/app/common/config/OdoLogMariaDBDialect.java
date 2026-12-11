package com.odolog.app.common.config;

import org.hibernate.dialect.DatabaseVersion;
import org.hibernate.dialect.MariaDBDialect;
import org.hibernate.engine.jdbc.dialect.spi.DialectResolutionInfo;
import org.hibernate.exception.LockAcquisitionException;
import org.hibernate.exception.spi.SQLExceptionConversionDelegate;

/**
 * MariaDB 방언 + 오류 1020(읽은 뒤 다른 트랜잭션이 바꾼 행) 을 잠금 실패로 분류
 * innodb_snapshot_isolation 이 동시 수정을 막을 때 나는 오류. 분류하지 않으면 409 CONCURRENT_UPDATE 대신 500
 * Hibernate 7 의 기본 방언은 1020 을 일반 오류로 둠(UserConcurrentUpdateTest)
 */
public class OdoLogMariaDBDialect extends MariaDBDialect {

    /** ER_CHECKREAD. Record has changed since last read */
    static final int RECORD_CHANGED_SINCE_LAST_READ = 1020;

    public OdoLogMariaDBDialect() {
        super();
    }

    public OdoLogMariaDBDialect(DatabaseVersion version) {
        super(version);
    }

    public OdoLogMariaDBDialect(DialectResolutionInfo info) {
        super(info);
    }

    @Override
    public SQLExceptionConversionDelegate buildSQLExceptionConversionDelegate() {
        SQLExceptionConversionDelegate base = super.buildSQLExceptionConversionDelegate();
        return (sqlException, message, sql) -> {
            if (sqlException.getErrorCode() == RECORD_CHANGED_SINCE_LAST_READ) {
                return new LockAcquisitionException(message, sqlException, sql);
            }
            return base == null ? null : base.convert(sqlException, message, sql);
        };
    }
}
