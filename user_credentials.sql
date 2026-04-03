-- ============================================================
-- 用户凭证表 - 用于存储登录信息和密码 (openGauss版)
-- ============================================================

-- 创建用户角色枚举类型
DROP TYPE IF EXISTS user_role_type CASCADE;
CREATE TYPE user_role_type AS ENUM ('admin', 'captain', 'driver', 'employee');

-- 创建用户凭证表
CREATE TABLE IF NOT EXISTS user_credentials (
    user_id SERIAL PRIMARY KEY,
    employee_id INT NOT NULL UNIQUE,
    username VARCHAR(50) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    salt VARCHAR(64) NOT NULL,
    role user_role_type DEFAULT 'employee',
    avatar VARCHAR(255) DEFAULT NULL,
    is_active SMALLINT DEFAULT 1,
    last_login TIMESTAMP,
    login_attempts INT DEFAULT 0,
    locked_until TIMESTAMP,
    password_reset_token VARCHAR(64),
    token_expires_at TIMESTAMP,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (employee_id) REFERENCES employee(employee_id) ON DELETE CASCADE
);

COMMENT ON TABLE user_credentials IS '用户登录凭证表';
COMMENT ON COLUMN user_credentials.user_id IS '用户ID';
COMMENT ON COLUMN user_credentials.employee_id IS '员工ID（关联employee表）';
COMMENT ON COLUMN user_credentials.username IS '登录用户名';
COMMENT ON COLUMN user_credentials.password_hash IS '密码哈希';
COMMENT ON COLUMN user_credentials.salt IS '密码盐值';
COMMENT ON COLUMN user_credentials.role IS '用户角色';
COMMENT ON COLUMN user_credentials.avatar IS '头像文件名';
COMMENT ON COLUMN user_credentials.is_active IS '账号是否激活';
COMMENT ON COLUMN user_credentials.last_login IS '最后登录时间';
COMMENT ON COLUMN user_credentials.login_attempts IS '登录失败次数';
COMMENT ON COLUMN user_credentials.locked_until IS '账号锁定截止时间';
COMMENT ON COLUMN user_credentials.password_reset_token IS '密码重置令牌';
COMMENT ON COLUMN user_credentials.token_expires_at IS '令牌过期时间';
COMMENT ON COLUMN user_credentials.created_at IS '创建时间';
COMMENT ON COLUMN user_credentials.updated_at IS '更新时间';

CREATE INDEX idx_username ON user_credentials(username);
CREATE INDEX idx_uc_employee_id ON user_credentials(employee_id);
CREATE INDEX idx_reset_token ON user_credentials(password_reset_token);

CREATE TRIGGER trg_user_credentials_updated_at
    BEFORE UPDATE ON user_credentials
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- 创建密码历史表
CREATE TABLE IF NOT EXISTS password_history (
    history_id SERIAL PRIMARY KEY,
    user_id INT NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (user_id) REFERENCES user_credentials(user_id) ON DELETE CASCADE
);

COMMENT ON TABLE password_history IS '密码历史记录表';

CREATE INDEX idx_ph_user_id ON password_history(user_id);

-- 插入默认管理员账号（密码：admin123）
INSERT INTO user_credentials (employee_id, username, password_hash, salt, role, is_active)
SELECT 1, 'admin',
       '70632ff10a681b1233a51c015d4f7b5f8ccd399d8926b51717792cead231637e',
       'default_salt',
       'admin',
       1
WHERE NOT EXISTS (SELECT 1 FROM user_credentials WHERE username = 'admin');

-- 为现有员工创建默认账号（密码：123456）
INSERT INTO user_credentials (employee_id, username, password_hash, salt, role, is_active)
SELECT
    e.employee_id,
    e.emp_code,
    encode(digest(CONCAT('123456', CONCAT('salt_', e.employee_id::TEXT)), 'sha256'), 'hex'),
    CONCAT('salt_', e.employee_id::TEXT),
    'employee',
    1
FROM employee e
WHERE NOT EXISTS (
    SELECT 1 FROM user_credentials uc WHERE uc.employee_id = e.employee_id
)
AND e.status = '在职';

-- 创建视图：用户信息视图
CREATE OR REPLACE VIEW v_user_info AS
SELECT
    uc.user_id,
    uc.employee_id,
    uc.username,
    e.emp_code,
    e.name,
    e.gender,
    e.phone,
    e.hire_date,
    e.status AS employee_status,
    uc.role,
    uc.avatar,
    uc.is_active,
    uc.last_login,
    uc.login_attempts,
    uc.locked_until,
    uc.created_at,
    uc.updated_at
FROM user_credentials uc
INNER JOIN employee e ON uc.employee_id = e.employee_id;

-- 查询所有用户信息
SELECT * FROM v_user_info ORDER BY created_at DESC;

SELECT '用户凭证表创建完成！' AS status;
