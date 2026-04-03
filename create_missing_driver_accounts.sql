-- 为现有的没有用户账号的司机创建账号 (openGauss版)
-- 默认密码：123456

-- 注意：openGauss 没有 UUID() 函数，使用 gen_random_uuid()::TEXT 替代
-- 需要先确保 pgcrypto 扩展可用（用于 digest 函数）

INSERT INTO user_credentials (employee_id, username, password_hash, salt, role, is_active)
SELECT
    e.employee_id,
    e.emp_code AS username,
    encode(digest(CONCAT('123456', gen_random_uuid()::TEXT), 'sha256'), 'hex') AS password_hash,
    gen_random_uuid()::TEXT AS salt,
    'driver' AS role,
    1 AS is_active
FROM employee e
INNER JOIN driver d ON e.employee_id = d.driver_id
LEFT JOIN user_credentials uc ON e.employee_id = uc.employee_id
WHERE uc.user_id IS NULL;

-- 查看结果
SELECT
    e.emp_code AS "工号",
    e.name AS "姓名",
    uc.username AS "用户名",
    uc.role AS "角色",
    '123456' AS "默认密码"
FROM employee e
INNER JOIN driver d ON e.employee_id = d.driver_id
INNER JOIN user_credentials uc ON e.employee_id = uc.employee_id
ORDER BY e.emp_code;

SELECT CONCAT('已为 ', COUNT(*)::TEXT, ' 个司机创建用户账号') AS "执行结果"
FROM employee e
INNER JOIN driver d ON e.employee_id = d.driver_id
INNER JOIN user_credentials uc ON e.employee_id = uc.employee_id;
