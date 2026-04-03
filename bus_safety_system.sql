-- ============================================================
-- 公交安全管理系统数据库设计 (openGauss版)
-- 数据库: bus_safety_system
-- 作者: AI Assistant
-- 创建日期: 2025-11-30
-- 迁移日期: 2026-04-03 (MySQL -> openGauss)
-- ============================================================

-- 创建数据库（需单独在gsql中执行）
-- DROP DATABASE IF EXISTS bus_safety_system;
-- CREATE DATABASE bus_safety_system ENCODING 'UTF8';
-- \c bus_safety_system

-- ============================================================
-- 第零部分：创建自定义枚举类型
-- ============================================================

DROP TYPE IF EXISTS gender_type CASCADE;
CREATE TYPE gender_type AS ENUM ('男', '女');

DROP TYPE IF EXISTS employee_status_type CASCADE;
CREATE TYPE employee_status_type AS ENUM ('在职', '离职', '休假');

DROP TYPE IF EXISTS route_status_type CASCADE;
CREATE TYPE route_status_type AS ENUM ('运营中', '停运', '调整中');

DROP TYPE IF EXISTS license_type_enum CASCADE;
CREATE TYPE license_type_enum AS ENUM ('A1', 'A3', 'B1');

DROP TYPE IF EXISTS bus_status_type CASCADE;
CREATE TYPE bus_status_type AS ENUM ('运营中', '维修中', '报废', '备用');

DROP TYPE IF EXISTS direction_type CASCADE;
CREATE TYPE direction_type AS ENUM ('上行', '下行');

DROP TYPE IF EXISTS severity_type CASCADE;
CREATE TYPE severity_type AS ENUM ('轻微', '一般', '严重', '特别严重');

DROP TYPE IF EXISTS violation_status_type CASCADE;
CREATE TYPE violation_status_type AS ENUM ('待处理', '已确认', '已申诉', '已撤销');

-- ============================================================
-- 第一部分：基础表结构设计（符合3NF规范化要求）
-- ============================================================

-- 自动更新updated_at的触发器函数
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- ------------------------------------------------------------
-- 1. 员工表（存储所有员工基础信息，包括队长和司机）
-- ------------------------------------------------------------
DROP TABLE IF EXISTS violation_record CASCADE;
DROP TABLE IF EXISTS route_station CASCADE;
DROP TABLE IF EXISTS bus CASCADE;
DROP TABLE IF EXISTS driver CASCADE;
DROP TABLE IF EXISTS route CASCADE;
DROP TABLE IF EXISTS fleet CASCADE;
DROP TABLE IF EXISTS station CASCADE;
DROP TABLE IF EXISTS violation_type CASCADE;
DROP TABLE IF EXISTS password_history CASCADE;
DROP TABLE IF EXISTS user_credentials CASCADE;
DROP TABLE IF EXISTS employee CASCADE;

CREATE TABLE employee (
    employee_id SERIAL PRIMARY KEY,
    emp_code VARCHAR(20) NOT NULL UNIQUE,
    name VARCHAR(50) NOT NULL,
    gender gender_type NOT NULL,
    id_card VARCHAR(18) NOT NULL UNIQUE,
    phone VARCHAR(11),
    address VARCHAR(200),
    hire_date DATE NOT NULL,
    status employee_status_type NOT NULL DEFAULT '在职',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT chk_id_card CHECK (LENGTH(id_card) = 18),
    CONSTRAINT chk_phone CHECK (phone IS NULL OR LENGTH(phone) = 11)
);

COMMENT ON TABLE employee IS '员工基础信息表';
COMMENT ON COLUMN employee.employee_id IS '员工ID';
COMMENT ON COLUMN employee.emp_code IS '员工工号';
COMMENT ON COLUMN employee.name IS '姓名';
COMMENT ON COLUMN employee.gender IS '性别';
COMMENT ON COLUMN employee.id_card IS '身份证号';
COMMENT ON COLUMN employee.phone IS '联系电话';
COMMENT ON COLUMN employee.address IS '家庭住址';
COMMENT ON COLUMN employee.hire_date IS '入职日期';
COMMENT ON COLUMN employee.status IS '员工状态';
COMMENT ON COLUMN employee.created_at IS '创建时间';
COMMENT ON COLUMN employee.updated_at IS '更新时间';

CREATE TRIGGER trg_employee_updated_at
    BEFORE UPDATE ON employee
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- ------------------------------------------------------------
-- 2. 车队表
-- ------------------------------------------------------------
CREATE TABLE fleet (
    fleet_id SERIAL PRIMARY KEY,
    fleet_code VARCHAR(20) NOT NULL UNIQUE,
    fleet_name VARCHAR(100) NOT NULL,
    captain_id INT,
    description VARCHAR(500),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE fleet IS '车队信息表';
COMMENT ON COLUMN fleet.fleet_id IS '车队ID';
COMMENT ON COLUMN fleet.fleet_code IS '车队编号';
COMMENT ON COLUMN fleet.fleet_name IS '车队名称';
COMMENT ON COLUMN fleet.captain_id IS '队长ID（员工ID）';
COMMENT ON COLUMN fleet.description IS '车队描述';
COMMENT ON COLUMN fleet.created_at IS '创建时间';
COMMENT ON COLUMN fleet.updated_at IS '更新时间';

CREATE TRIGGER trg_fleet_updated_at
    BEFORE UPDATE ON fleet
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- ------------------------------------------------------------
-- 3. 线路表
-- ------------------------------------------------------------
CREATE TABLE route (
    route_id SERIAL PRIMARY KEY,
    route_code VARCHAR(20) NOT NULL UNIQUE,
    route_name VARCHAR(100) NOT NULL,
    fleet_id INT NOT NULL,
    start_station VARCHAR(100),
    end_station VARCHAR(100),
    total_distance DECIMAL(10,2),
    ticket_price DECIMAL(5,2),
    status route_status_type NOT NULL DEFAULT '运营中',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE route IS '公交线路表';
COMMENT ON COLUMN route.route_id IS '线路ID';
COMMENT ON COLUMN route.route_code IS '线路编号（如：101路）';
COMMENT ON COLUMN route.route_name IS '线路名称';
COMMENT ON COLUMN route.fleet_id IS '所属车队ID';
COMMENT ON COLUMN route.start_station IS '起点站';
COMMENT ON COLUMN route.end_station IS '终点站';
COMMENT ON COLUMN route.total_distance IS '总里程（公里）';
COMMENT ON COLUMN route.ticket_price IS '票价（元）';
COMMENT ON COLUMN route.status IS '线路状态';
COMMENT ON COLUMN route.created_at IS '创建时间';
COMMENT ON COLUMN route.updated_at IS '更新时间';

CREATE TRIGGER trg_route_updated_at
    BEFORE UPDATE ON route
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- ------------------------------------------------------------
-- 4. 司机表（员工的扩展，仅存储司机特有信息）
-- ------------------------------------------------------------
CREATE TABLE driver (
    driver_id INT PRIMARY KEY,
    license_no VARCHAR(20) NOT NULL UNIQUE,
    license_type license_type_enum NOT NULL DEFAULT 'A3',
    license_expire_date DATE NOT NULL,
    route_id INT,
    is_route_captain SMALLINT NOT NULL DEFAULT 0,
    driving_years INT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT chk_driving_years CHECK (driving_years IS NULL OR driving_years >= 0)
);

COMMENT ON TABLE driver IS '司机信息表（员工扩展）';
COMMENT ON COLUMN driver.driver_id IS '司机ID（与员工ID相同）';
COMMENT ON COLUMN driver.license_no IS '驾驶证号';
COMMENT ON COLUMN driver.license_type IS '驾照类型';
COMMENT ON COLUMN driver.license_expire_date IS '驾照有效期';
COMMENT ON COLUMN driver.route_id IS '所属线路ID';
COMMENT ON COLUMN driver.is_route_captain IS '是否为路队长（0:否 1:是）';
COMMENT ON COLUMN driver.driving_years IS '驾龄（年）';
COMMENT ON COLUMN driver.created_at IS '创建时间';
COMMENT ON COLUMN driver.updated_at IS '更新时间';

CREATE TRIGGER trg_driver_updated_at
    BEFORE UPDATE ON driver
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- ------------------------------------------------------------
-- 5. 车辆表
-- ------------------------------------------------------------
CREATE TABLE bus (
    bus_id SERIAL PRIMARY KEY,
    plate_number VARCHAR(10) NOT NULL UNIQUE,
    bus_code VARCHAR(20) NOT NULL UNIQUE,
    model VARCHAR(50),
    brand VARCHAR(50),
    seats INT,
    purchase_date DATE,
    route_id INT,
    status bus_status_type NOT NULL DEFAULT '运营中',
    last_maintenance_date DATE,
    next_maintenance_date DATE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT chk_seats CHECK (seats IS NULL OR seats > 0)
);

COMMENT ON TABLE bus IS '公交车辆表';
COMMENT ON COLUMN bus.bus_id IS '车辆ID';
COMMENT ON COLUMN bus.plate_number IS '车牌号';
COMMENT ON COLUMN bus.bus_code IS '车辆编号';
COMMENT ON COLUMN bus.model IS '车型';
COMMENT ON COLUMN bus.brand IS '品牌';
COMMENT ON COLUMN bus.seats IS '座位数';
COMMENT ON COLUMN bus.purchase_date IS '购置日期';
COMMENT ON COLUMN bus.route_id IS '所属线路ID';
COMMENT ON COLUMN bus.status IS '车辆状态';
COMMENT ON COLUMN bus.last_maintenance_date IS '上次保养日期';
COMMENT ON COLUMN bus.next_maintenance_date IS '下次保养日期';
COMMENT ON COLUMN bus.created_at IS '创建时间';
COMMENT ON COLUMN bus.updated_at IS '更新时间';

CREATE TRIGGER trg_bus_updated_at
    BEFORE UPDATE ON bus
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- ------------------------------------------------------------
-- 6. 站点表
-- ------------------------------------------------------------
CREATE TABLE station (
    station_id SERIAL PRIMARY KEY,
    station_code VARCHAR(20) NOT NULL UNIQUE,
    station_name VARCHAR(100) NOT NULL,
    address VARCHAR(200),
    longitude DECIMAL(10,7),
    latitude DECIMAL(10,7),
    has_shelter SMALLINT DEFAULT 1,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE station IS '公交站点表';
COMMENT ON COLUMN station.station_id IS '站点ID';
COMMENT ON COLUMN station.station_code IS '站点编号';
COMMENT ON COLUMN station.station_name IS '站点名称';
COMMENT ON COLUMN station.address IS '详细地址';
COMMENT ON COLUMN station.longitude IS '经度';
COMMENT ON COLUMN station.latitude IS '纬度';
COMMENT ON COLUMN station.has_shelter IS '是否有候车亭';
COMMENT ON COLUMN station.created_at IS '创建时间';
COMMENT ON COLUMN station.updated_at IS '更新时间';

CREATE TRIGGER trg_station_updated_at
    BEFORE UPDATE ON station
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- ------------------------------------------------------------
-- 7. 线路站点关联表（多对多关系）
-- ------------------------------------------------------------
CREATE TABLE route_station (
    route_id INT NOT NULL,
    station_id INT NOT NULL,
    sequence_no INT NOT NULL,
    direction direction_type NOT NULL DEFAULT '上行',
    distance_from_start DECIMAL(10,2),

    PRIMARY KEY (route_id, station_id, direction),

    CONSTRAINT chk_sequence CHECK (sequence_no > 0)
);

COMMENT ON TABLE route_station IS '线路站点关联表';
COMMENT ON COLUMN route_station.route_id IS '线路ID';
COMMENT ON COLUMN route_station.station_id IS '站点ID';
COMMENT ON COLUMN route_station.sequence_no IS '站点顺序（从1开始）';
COMMENT ON COLUMN route_station.direction IS '方向';
COMMENT ON COLUMN route_station.distance_from_start IS '距起点距离（公里）';

-- ------------------------------------------------------------
-- 8. 违章类型表
-- ------------------------------------------------------------
CREATE TABLE violation_type (
    type_id SERIAL PRIMARY KEY,
    type_code VARCHAR(20) NOT NULL UNIQUE,
    type_name VARCHAR(100) NOT NULL,
    description VARCHAR(500),
    penalty_points INT DEFAULT 0,
    fine_amount DECIMAL(10,2) DEFAULT 0.00,
    severity severity_type NOT NULL DEFAULT '一般',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT chk_penalty_points CHECK (penalty_points >= 0),
    CONSTRAINT chk_fine_amount CHECK (fine_amount >= 0)
);

COMMENT ON TABLE violation_type IS '违章类型表';
COMMENT ON COLUMN violation_type.type_id IS '违章类型ID';
COMMENT ON COLUMN violation_type.type_code IS '违章代码';
COMMENT ON COLUMN violation_type.type_name IS '违章名称';
COMMENT ON COLUMN violation_type.description IS '违章描述';
COMMENT ON COLUMN violation_type.penalty_points IS '扣分';
COMMENT ON COLUMN violation_type.fine_amount IS '罚款金额';
COMMENT ON COLUMN violation_type.severity IS '严重程度';
COMMENT ON COLUMN violation_type.created_at IS '创建时间';
COMMENT ON COLUMN violation_type.updated_at IS '更新时间';

CREATE TRIGGER trg_violation_type_updated_at
    BEFORE UPDATE ON violation_type
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- ------------------------------------------------------------
-- 9. 违章记录表（核心业务表）
-- ------------------------------------------------------------
CREATE TABLE violation_record (
    record_id SERIAL PRIMARY KEY,
    driver_id INT NOT NULL,
    bus_id INT NOT NULL,
    fleet_id INT NOT NULL,
    route_id INT NOT NULL,
    station_id INT,
    violation_type_id INT NOT NULL,
    violation_time TIMESTAMP NOT NULL,
    violation_location VARCHAR(200),
    recorded_by INT NOT NULL,
    record_time TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    evidence_url VARCHAR(500),
    video_url VARCHAR(500),
    remarks VARCHAR(500),
    status violation_status_type NOT NULL DEFAULT '待处理',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE violation_record IS '违章记录表';
COMMENT ON COLUMN violation_record.record_id IS '违章记录ID';
COMMENT ON COLUMN violation_record.driver_id IS '违章司机ID';
COMMENT ON COLUMN violation_record.bus_id IS '违章车辆ID';
COMMENT ON COLUMN violation_record.fleet_id IS '所属车队ID';
COMMENT ON COLUMN violation_record.route_id IS '所属线路ID';
COMMENT ON COLUMN violation_record.station_id IS '违章发生站点ID（可为空）';
COMMENT ON COLUMN violation_record.violation_type_id IS '违章类型ID';
COMMENT ON COLUMN violation_record.violation_time IS '违章发生时间';
COMMENT ON COLUMN violation_record.violation_location IS '违章地点描述';
COMMENT ON COLUMN violation_record.recorded_by IS '记录人ID（队长或路队长）';
COMMENT ON COLUMN violation_record.record_time IS '记录时间';
COMMENT ON COLUMN violation_record.evidence_url IS '证据材料URL';
COMMENT ON COLUMN violation_record.video_url IS '违章视频URL';
COMMENT ON COLUMN violation_record.remarks IS '备注说明';
COMMENT ON COLUMN violation_record.status IS '处理状态';
COMMENT ON COLUMN violation_record.created_at IS '创建时间';
COMMENT ON COLUMN violation_record.updated_at IS '更新时间';

CREATE TRIGGER trg_violation_record_updated_at
    BEFORE UPDATE ON violation_record
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- ============================================================
-- 第二部分：添加外键约束（参照完整性）
-- ============================================================

ALTER TABLE fleet
    ADD CONSTRAINT fk_fleet_captain
    FOREIGN KEY (captain_id) REFERENCES employee(employee_id)
    ON DELETE SET NULL ON UPDATE CASCADE;

ALTER TABLE route
    ADD CONSTRAINT fk_route_fleet
    FOREIGN KEY (fleet_id) REFERENCES fleet(fleet_id)
    ON DELETE RESTRICT ON UPDATE CASCADE;

ALTER TABLE driver
    ADD CONSTRAINT fk_driver_employee
    FOREIGN KEY (driver_id) REFERENCES employee(employee_id)
    ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE driver
    ADD CONSTRAINT fk_driver_route
    FOREIGN KEY (route_id) REFERENCES route(route_id)
    ON DELETE SET NULL ON UPDATE CASCADE;

ALTER TABLE bus
    ADD CONSTRAINT fk_bus_route
    FOREIGN KEY (route_id) REFERENCES route(route_id)
    ON DELETE SET NULL ON UPDATE CASCADE;

ALTER TABLE route_station
    ADD CONSTRAINT fk_rs_route
    FOREIGN KEY (route_id) REFERENCES route(route_id)
    ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE route_station
    ADD CONSTRAINT fk_rs_station
    FOREIGN KEY (station_id) REFERENCES station(station_id)
    ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE violation_record
    ADD CONSTRAINT fk_vr_driver
    FOREIGN KEY (driver_id) REFERENCES driver(driver_id)
    ON DELETE RESTRICT ON UPDATE CASCADE;

ALTER TABLE violation_record
    ADD CONSTRAINT fk_vr_bus
    FOREIGN KEY (bus_id) REFERENCES bus(bus_id)
    ON DELETE RESTRICT ON UPDATE CASCADE;

ALTER TABLE violation_record
    ADD CONSTRAINT fk_vr_fleet
    FOREIGN KEY (fleet_id) REFERENCES fleet(fleet_id)
    ON DELETE RESTRICT ON UPDATE CASCADE;

ALTER TABLE violation_record
    ADD CONSTRAINT fk_vr_route
    FOREIGN KEY (route_id) REFERENCES route(route_id)
    ON DELETE RESTRICT ON UPDATE CASCADE;

ALTER TABLE violation_record
    ADD CONSTRAINT fk_vr_station
    FOREIGN KEY (station_id) REFERENCES station(station_id)
    ON DELETE SET NULL ON UPDATE CASCADE;

ALTER TABLE violation_record
    ADD CONSTRAINT fk_vr_type
    FOREIGN KEY (violation_type_id) REFERENCES violation_type(type_id)
    ON DELETE RESTRICT ON UPDATE CASCADE;

ALTER TABLE violation_record
    ADD CONSTRAINT fk_vr_recorder
    FOREIGN KEY (recorded_by) REFERENCES employee(employee_id)
    ON DELETE RESTRICT ON UPDATE CASCADE;

-- ============================================================
-- 第三部分：创建索引（加速查询）
-- ============================================================

CREATE INDEX idx_employee_name ON employee(name);
CREATE INDEX idx_employee_status ON employee(status);
CREATE INDEX idx_employee_hire_date ON employee(hire_date);

CREATE INDEX idx_fleet_name ON fleet(fleet_name);

CREATE INDEX idx_route_fleet ON route(fleet_id);
CREATE INDEX idx_route_status ON route(status);

CREATE INDEX idx_driver_route ON driver(route_id);
CREATE INDEX idx_driver_route_captain ON driver(is_route_captain);

CREATE INDEX idx_bus_route ON bus(route_id);
CREATE INDEX idx_bus_status ON bus(status);

CREATE INDEX idx_station_name ON station(station_name);

CREATE INDEX idx_rs_station ON route_station(station_id);

CREATE INDEX idx_vr_driver ON violation_record(driver_id);
CREATE INDEX idx_vr_bus ON violation_record(bus_id);
CREATE INDEX idx_vr_fleet ON violation_record(fleet_id);
CREATE INDEX idx_vr_route ON violation_record(route_id);
CREATE INDEX idx_vr_type ON violation_record(violation_type_id);
CREATE INDEX idx_vr_violation_time ON violation_record(violation_time);
CREATE INDEX idx_vr_status ON violation_record(status);
CREATE INDEX idx_vr_recorder ON violation_record(recorded_by);

CREATE INDEX idx_vr_fleet_time ON violation_record(fleet_id, violation_time);
CREATE INDEX idx_vr_driver_time ON violation_record(driver_id, violation_time);
CREATE INDEX idx_vr_route_time ON violation_record(route_id, violation_time);

-- ============================================================
-- 第四部分：创建视图（简化查询）
-- ============================================================

-- 视图1：司机完整信息视图
CREATE OR REPLACE VIEW v_driver_info AS
SELECT
    d.driver_id,
    e.emp_code,
    e.name AS driver_name,
    e.gender,
    e.id_card,
    e.phone,
    e.hire_date,
    e.status AS emp_status,
    d.license_no,
    d.license_type,
    d.license_expire_date,
    d.driving_years,
    d.is_route_captain,
    d.route_id,
    r.route_code,
    r.route_name,
    f.fleet_id,
    f.fleet_code,
    f.fleet_name
FROM driver d
INNER JOIN employee e ON d.driver_id = e.employee_id
LEFT JOIN route r ON d.route_id = r.route_id
LEFT JOIN fleet f ON r.fleet_id = f.fleet_id;

-- 视图2：车队完整信息视图
CREATE OR REPLACE VIEW v_fleet_info AS
SELECT
    f.fleet_id,
    f.fleet_code,
    f.fleet_name,
    f.captain_id,
    e.emp_code AS captain_emp_code,
    e.name AS captain_name,
    e.phone AS captain_phone,
    f.description,
    (SELECT COUNT(*) FROM route r WHERE r.fleet_id = f.fleet_id) AS route_count,
    (SELECT COUNT(*) FROM bus b
     INNER JOIN route r ON b.route_id = r.route_id
     WHERE r.fleet_id = f.fleet_id) AS bus_count
FROM fleet f
LEFT JOIN employee e ON f.captain_id = e.employee_id;

-- 视图3：线路完整信息视图
CREATE OR REPLACE VIEW v_route_info AS
SELECT
    r.route_id,
    r.route_code,
    r.route_name,
    r.start_station,
    r.end_station,
    r.total_distance,
    r.ticket_price,
    r.status,
    f.fleet_id,
    f.fleet_code,
    f.fleet_name,
    (SELECT COUNT(*) FROM driver d WHERE d.route_id = r.route_id) AS driver_count,
    (SELECT COUNT(*) FROM bus b WHERE b.route_id = r.route_id) AS bus_count,
    (SELECT e.name FROM driver d
     INNER JOIN employee e ON d.driver_id = e.employee_id
     WHERE d.route_id = r.route_id AND d.is_route_captain = 1 LIMIT 1) AS route_captain_name
FROM route r
INNER JOIN fleet f ON r.fleet_id = f.fleet_id;

-- 视图4：违章记录详细视图
CREATE OR REPLACE VIEW v_violation_detail AS
SELECT
    vr.record_id,
    vr.violation_time,
    vr.violation_location,
    vr.record_time,
    vr.status AS record_status,
    vr.remarks,
    vr.driver_id,
    e_driver.emp_code AS driver_emp_code,
    e_driver.name AS driver_name,
    vr.bus_id,
    b.plate_number,
    b.bus_code,
    vr.fleet_id,
    f.fleet_code,
    f.fleet_name,
    vr.route_id,
    r.route_code,
    r.route_name,
    vr.station_id,
    s.station_name,
    vr.violation_type_id,
    vt.type_code AS violation_code,
    vt.type_name AS violation_name,
    vt.penalty_points,
    vt.fine_amount,
    vt.severity,
    vr.recorded_by,
    e_recorder.emp_code AS recorder_emp_code,
    e_recorder.name AS recorder_name
FROM violation_record vr
INNER JOIN driver d ON vr.driver_id = d.driver_id
INNER JOIN employee e_driver ON d.driver_id = e_driver.employee_id
INNER JOIN bus b ON vr.bus_id = b.bus_id
INNER JOIN fleet f ON vr.fleet_id = f.fleet_id
INNER JOIN route r ON vr.route_id = r.route_id
LEFT JOIN station s ON vr.station_id = s.station_id
INNER JOIN violation_type vt ON vr.violation_type_id = vt.type_id
INNER JOIN employee e_recorder ON vr.recorded_by = e_recorder.employee_id;

-- 视图5：司机违章统计视图
CREATE OR REPLACE VIEW v_driver_violation_stats AS
SELECT
    d.driver_id,
    e.emp_code,
    e.name AS driver_name,
    r.route_code,
    r.route_name,
    f.fleet_name,
    COUNT(vr.record_id) AS total_violations,
    COALESCE(SUM(vt.penalty_points), 0) AS total_penalty_points,
    COALESCE(SUM(vt.fine_amount), 0) AS total_fine_amount,
    SUM(CASE WHEN vt.severity::TEXT IN ('严重', '特别严重') THEN 1 ELSE 0 END) AS serious_violations
FROM driver d
INNER JOIN employee e ON d.driver_id = e.employee_id
LEFT JOIN route r ON d.route_id = r.route_id
LEFT JOIN fleet f ON r.fleet_id = f.fleet_id
LEFT JOIN violation_record vr ON d.driver_id = vr.driver_id AND vr.status != '已撤销'
LEFT JOIN violation_type vt ON vr.violation_type_id = vt.type_id
GROUP BY d.driver_id, e.emp_code, e.name, r.route_code, r.route_name, f.fleet_name;

-- 视图6：车队违章统计视图
CREATE OR REPLACE VIEW v_fleet_violation_stats AS
SELECT
    f.fleet_id,
    f.fleet_code,
    f.fleet_name,
    COUNT(vr.record_id) AS total_violations,
    COALESCE(SUM(vt.penalty_points), 0) AS total_penalty_points,
    COALESCE(SUM(vt.fine_amount), 0) AS total_fine_amount,
    COUNT(DISTINCT vr.driver_id) AS violated_driver_count
FROM fleet f
LEFT JOIN violation_record vr ON f.fleet_id = vr.fleet_id AND vr.status != '已撤销'
LEFT JOIN violation_type vt ON vr.violation_type_id = vt.type_id
GROUP BY f.fleet_id, f.fleet_code, f.fleet_name;

-- ============================================================
-- 第五部分：创建存储过程/函数（PL/pgSQL）
-- ============================================================

-- 存储过程1：添加违章记录
CREATE OR REPLACE FUNCTION sp_add_violation_record(
    p_driver_id INT,
    p_bus_id INT,
    p_station_id INT,
    p_violation_type_id INT,
    p_violation_time TIMESTAMP,
    p_violation_location VARCHAR(200),
    p_recorded_by INT,
    p_remarks VARCHAR(500),
    OUT p_result INT,
    OUT p_message VARCHAR(200)
) AS $$
DECLARE
    v_fleet_id INT;
    v_route_id INT;
    v_is_authorized INT DEFAULT 0;
BEGIN
    -- 获取司机所属的线路和车队
    SELECT r.fleet_id, d.route_id INTO v_fleet_id, v_route_id
    FROM driver d
    INNER JOIN route r ON d.route_id = r.route_id
    WHERE d.driver_id = p_driver_id;

    IF v_route_id IS NULL THEN
        p_result := -2;
        p_message := '司机不存在或未分配线路';
        RETURN;
    END IF;

    -- 验证记录人权限
    SELECT COUNT(*) INTO v_is_authorized
    FROM (
        SELECT captain_id AS auth_id FROM fleet WHERE fleet_id = v_fleet_id AND captain_id = p_recorded_by
        UNION
        SELECT driver_id AS auth_id FROM driver WHERE route_id = v_route_id AND is_route_captain = 1 AND driver_id = p_recorded_by
    ) auth_check;

    IF v_is_authorized = 0 THEN
        p_result := -3;
        p_message := '无权限录入违章记录，仅队长或路队长可操作';
        RETURN;
    END IF;

    -- 插入违章记录
    INSERT INTO violation_record (
        driver_id, bus_id, fleet_id, route_id, station_id,
        violation_type_id, violation_time, violation_location,
        recorded_by, remarks
    ) VALUES (
        p_driver_id, p_bus_id, v_fleet_id, v_route_id, p_station_id,
        p_violation_type_id, p_violation_time, p_violation_location,
        p_recorded_by, p_remarks
    ) RETURNING record_id INTO p_result;

    p_message := '违章记录添加成功';

EXCEPTION WHEN OTHERS THEN
    p_result := -1;
    p_message := '系统错误，请联系管理员';
END;
$$ LANGUAGE plpgsql;

-- 存储过程2：查询司机违章历史
CREATE OR REPLACE FUNCTION sp_get_driver_violations(
    p_driver_id INT,
    p_start_date DATE,
    p_end_date DATE
) RETURNS TABLE (
    record_id INT,
    violation_time TIMESTAMP,
    violation_type VARCHAR(100),
    severity severity_type,
    penalty_points INT,
    fine_amount DECIMAL(10,2),
    plate_number VARCHAR(10),
    route_code VARCHAR(20),
    station_name VARCHAR(100),
    violation_location VARCHAR(200),
    status violation_status_type,
    recorder_name VARCHAR(50),
    remarks VARCHAR(500)
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        vr.record_id,
        vr.violation_time,
        vt.type_name AS violation_type,
        vt.severity,
        vt.penalty_points,
        vt.fine_amount,
        b.plate_number,
        r.route_code,
        s.station_name,
        vr.violation_location,
        vr.status,
        e.name AS recorder_name,
        vr.remarks
    FROM violation_record vr
    INNER JOIN violation_type vt ON vr.violation_type_id = vt.type_id
    INNER JOIN bus b ON vr.bus_id = b.bus_id
    INNER JOIN route r ON vr.route_id = r.route_id
    LEFT JOIN station s ON vr.station_id = s.station_id
    INNER JOIN employee e ON vr.recorded_by = e.employee_id
    WHERE vr.driver_id = p_driver_id
      AND (p_start_date IS NULL OR vr.violation_time::DATE >= p_start_date)
      AND (p_end_date IS NULL OR vr.violation_time::DATE <= p_end_date)
    ORDER BY vr.violation_time DESC;
END;
$$ LANGUAGE plpgsql;

-- 存储过程3：统计指定时间段内各车队违章情况
CREATE OR REPLACE FUNCTION sp_fleet_violation_report(
    p_start_date DATE,
    p_end_date DATE
) RETURNS TABLE (
    fleet_code VARCHAR(20),
    fleet_name VARCHAR(100),
    violation_count BIGINT,
    minor_count BIGINT,
    normal_count BIGINT,
    serious_count BIGINT,
    critical_count BIGINT,
    total_points BIGINT,
    total_fine DECIMAL,
    involved_drivers BIGINT
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        f.fleet_code,
        f.fleet_name,
        COUNT(vr.record_id) AS violation_count,
        SUM(CASE WHEN vt.severity = '轻微' THEN 1 ELSE 0 END) AS minor_count,
        SUM(CASE WHEN vt.severity = '一般' THEN 1 ELSE 0 END) AS normal_count,
        SUM(CASE WHEN vt.severity = '严重' THEN 1 ELSE 0 END) AS serious_count,
        SUM(CASE WHEN vt.severity = '特别严重' THEN 1 ELSE 0 END) AS critical_count,
        COALESCE(SUM(vt.penalty_points), 0) AS total_points,
        COALESCE(SUM(vt.fine_amount), 0) AS total_fine,
        COUNT(DISTINCT vr.driver_id) AS involved_drivers
    FROM fleet f
    LEFT JOIN violation_record vr ON f.fleet_id = vr.fleet_id
        AND vr.status != '已撤销'
        AND (p_start_date IS NULL OR vr.violation_time::DATE >= p_start_date)
        AND (p_end_date IS NULL OR vr.violation_time::DATE <= p_end_date)
    LEFT JOIN violation_type vt ON vr.violation_type_id = vt.type_id
    GROUP BY f.fleet_id, f.fleet_code, f.fleet_name
    ORDER BY violation_count DESC;
END;
$$ LANGUAGE plpgsql;

-- 存储过程4：添加新司机
CREATE OR REPLACE FUNCTION sp_add_driver(
    p_emp_code VARCHAR(20),
    p_name VARCHAR(50),
    p_gender gender_type,
    p_id_card VARCHAR(18),
    p_phone VARCHAR(11),
    p_address VARCHAR(200),
    p_hire_date DATE,
    p_license_no VARCHAR(20),
    p_license_type license_type_enum,
    p_license_expire_date DATE,
    p_driving_years INT,
    p_route_id INT,
    OUT p_driver_id INT,
    OUT p_message VARCHAR(200)
) AS $$
DECLARE
    v_employee_id INT;
BEGIN
    -- 先创建员工记录
    INSERT INTO employee (emp_code, name, gender, id_card, phone, address, hire_date)
    VALUES (p_emp_code, p_name, p_gender, p_id_card, p_phone, p_address, p_hire_date)
    RETURNING employee_id INTO v_employee_id;

    -- 创建司机记录
    INSERT INTO driver (driver_id, license_no, license_type, license_expire_date, driving_years, route_id)
    VALUES (v_employee_id, p_license_no, p_license_type, p_license_expire_date, p_driving_years, p_route_id);

    p_driver_id := v_employee_id;
    p_message := '司机添加成功';

EXCEPTION WHEN OTHERS THEN
    p_driver_id := -1;
    p_message := '添加失败，请检查数据是否重复';
END;
$$ LANGUAGE plpgsql;

-- 存储过程5：设置路队长
CREATE OR REPLACE FUNCTION sp_set_route_captain(
    p_route_id INT,
    p_driver_id INT,
    OUT p_result INT,
    OUT p_message VARCHAR(200)
) AS $$
DECLARE
    v_current_route INT;
BEGIN
    SELECT route_id INTO v_current_route FROM driver WHERE driver_id = p_driver_id;

    IF v_current_route IS NULL THEN
        p_result := -1;
        p_message := '司机不存在';
    ELSIF v_current_route != p_route_id THEN
        p_result := -2;
        p_message := '该司机不属于此线路';
    ELSE
        UPDATE driver SET is_route_captain = 0 WHERE route_id = p_route_id;
        UPDATE driver SET is_route_captain = 1 WHERE driver_id = p_driver_id;
        p_result := 1;
        p_message := '路队长设置成功';
    END IF;
END;
$$ LANGUAGE plpgsql;

-- 存储过程6：更新违章记录状态
CREATE OR REPLACE FUNCTION sp_update_violation_status(
    p_record_id INT,
    p_new_status violation_status_type,
    p_operator_id INT,
    OUT p_result INT,
    OUT p_message VARCHAR(200)
) AS $$
DECLARE
    v_fleet_id INT;
    v_route_id INT;
    v_is_authorized INT DEFAULT 0;
BEGIN
    SELECT fleet_id, route_id INTO v_fleet_id, v_route_id
    FROM violation_record WHERE record_id = p_record_id;

    IF v_fleet_id IS NULL THEN
        p_result := -1;
        p_message := '违章记录不存在';
    ELSE
        SELECT COUNT(*) INTO v_is_authorized
        FROM (
            SELECT captain_id AS auth_id FROM fleet WHERE fleet_id = v_fleet_id AND captain_id = p_operator_id
            UNION
            SELECT driver_id AS auth_id FROM driver WHERE route_id = v_route_id AND is_route_captain = 1 AND driver_id = p_operator_id
        ) auth_check;

        IF v_is_authorized = 0 THEN
            p_result := -2;
            p_message := '无权限操作此记录';
        ELSE
            UPDATE violation_record SET status = p_new_status WHERE record_id = p_record_id;
            p_result := 1;
            p_message := '状态更新成功';
        END IF;
    END IF;
END;
$$ LANGUAGE plpgsql;

-- ============================================================
-- 第六部分：创建函数
-- ============================================================

-- 函数1：获取司机总违章次数
CREATE OR REPLACE FUNCTION fn_get_driver_violation_count(p_driver_id INT)
RETURNS INT AS $$
DECLARE
    v_count INT;
BEGIN
    SELECT COUNT(*) INTO v_count
    FROM violation_record
    WHERE driver_id = p_driver_id AND status != '已撤销';
    RETURN COALESCE(v_count, 0);
END;
$$ LANGUAGE plpgsql;

-- 函数2：获取司机总扣分
CREATE OR REPLACE FUNCTION fn_get_driver_penalty_points(p_driver_id INT)
RETURNS INT AS $$
DECLARE
    v_points INT;
BEGIN
    SELECT SUM(vt.penalty_points) INTO v_points
    FROM violation_record vr
    INNER JOIN violation_type vt ON vr.violation_type_id = vt.type_id
    WHERE vr.driver_id = p_driver_id AND vr.status != '已撤销';
    RETURN COALESCE(v_points, 0);
END;
$$ LANGUAGE plpgsql;

-- 函数3：获取车队当月违章次数
CREATE OR REPLACE FUNCTION fn_get_fleet_monthly_violations(p_fleet_id INT)
RETURNS INT AS $$
DECLARE
    v_count INT;
BEGIN
    SELECT COUNT(*) INTO v_count
    FROM violation_record
    WHERE fleet_id = p_fleet_id
      AND status != '已撤销'
      AND EXTRACT(YEAR FROM violation_time) = EXTRACT(YEAR FROM CURRENT_DATE)
      AND EXTRACT(MONTH FROM violation_time) = EXTRACT(MONTH FROM CURRENT_DATE);
    RETURN COALESCE(v_count, 0);
END;
$$ LANGUAGE plpgsql;

-- 函数4：检查员工是否有管理权限
CREATE OR REPLACE FUNCTION fn_has_management_authority(p_employee_id INT)
RETURNS BOOLEAN AS $$
DECLARE
    v_is_captain INT DEFAULT 0;
    v_is_route_captain INT DEFAULT 0;
BEGIN
    SELECT COUNT(*) INTO v_is_captain FROM fleet WHERE captain_id = p_employee_id;
    SELECT COUNT(*) INTO v_is_route_captain FROM driver WHERE driver_id = p_employee_id AND is_route_captain = 1;
    RETURN (v_is_captain > 0 OR v_is_route_captain > 0);
END;
$$ LANGUAGE plpgsql;

-- 函数5：获取线路名称
CREATE OR REPLACE FUNCTION fn_get_route_name(p_route_id INT)
RETURNS VARCHAR(100) AS $$
DECLARE
    v_name VARCHAR(100);
BEGIN
    SELECT route_name INTO v_name FROM route WHERE route_id = p_route_id;
    RETURN v_name;
END;
$$ LANGUAGE plpgsql;

-- ============================================================
-- 第七部分：创建触发器
-- ============================================================

-- 触发器函数1：确保每条线路只有一个路队长
CREATE OR REPLACE FUNCTION trg_fn_before_driver_update()
RETURNS TRIGGER AS $$
DECLARE
    v_existing_captain INT;
BEGIN
    IF NEW.is_route_captain = 1 AND OLD.is_route_captain = 0 THEN
        SELECT driver_id INTO v_existing_captain
        FROM driver
        WHERE route_id = NEW.route_id AND is_route_captain = 1 AND driver_id != NEW.driver_id
        LIMIT 1;

        IF v_existing_captain IS NOT NULL THEN
            RAISE EXCEPTION '该线路已有路队长，请先取消原路队长资格';
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_before_driver_update
    BEFORE UPDATE ON driver
    FOR EACH ROW
    EXECUTE FUNCTION trg_fn_before_driver_update();

-- 触发器函数2：违章记录插入时自动填充车队ID
CREATE OR REPLACE FUNCTION trg_fn_before_violation_insert()
RETURNS TRIGGER AS $$
DECLARE
    v_fleet_id INT;
    v_route_id INT;
BEGIN
    IF NEW.fleet_id IS NULL OR NEW.route_id IS NULL THEN
        SELECT r.fleet_id, d.route_id INTO v_fleet_id, v_route_id
        FROM driver d
        INNER JOIN route r ON d.route_id = r.route_id
        WHERE d.driver_id = NEW.driver_id;

        IF NEW.fleet_id IS NULL THEN
            NEW.fleet_id := v_fleet_id;
        END IF;

        IF NEW.route_id IS NULL THEN
            NEW.route_id := v_route_id;
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_before_violation_insert
    BEFORE INSERT ON violation_record
    FOR EACH ROW
    EXECUTE FUNCTION trg_fn_before_violation_insert();

-- ============================================================
-- 第八部分：插入测试数据
-- ============================================================

-- 插入违章类型基础数据
INSERT INTO violation_type (type_code, type_name, description, penalty_points, fine_amount, severity) VALUES
('VT001', '闯红灯', '驾驶机动车违反交通信号灯通行', 6, 200.00, '严重'),
('VT002', '未礼让斑马线', '机动车行经人行横道时，应当减速行驶；遇行人正在通过人行横道，应当停车让行', 3, 100.00, '一般'),
('VT003', '压线', '机动车违反禁止标线指示', 3, 100.00, '一般'),
('VT004', '违章停车', '机动车违反规定停放、临时停车', 0, 200.00, '轻微'),
('VT005', '超速行驶', '驾驶机动车超过规定时速', 6, 200.00, '严重'),
('VT006', '疲劳驾驶', '连续驾驶机动车超过4小时未停车休息', 6, 200.00, '严重'),
('VT007', '接打电话', '驾驶机动车时拨打接听手持电话', 2, 50.00, '轻微'),
('VT008', '未系安全带', '驾驶人未按规定使用安全带', 0, 50.00, '轻微'),
('VT009', '变道不打灯', '变更车道时不按规定使用灯光', 1, 50.00, '轻微'),
('VT010', '逆向行驶', '机动车逆向行驶', 12, 200.00, '特别严重');

-- 插入员工数据（先插入队长）
INSERT INTO employee (emp_code, name, gender, id_card, phone, address, hire_date, status) VALUES
('EMP001', '郑旭', '男', '510101198001011234', '13800000001', '成都市武侯区人民南路100号', '2010-03-15', '在职'),
('EMP002', '李建国', '男', '510102198205152345', '13800000002', '成都市青羊区蜀都大道200号', '2012-06-20', '在职'),
('EMP003', '王志强', '男', '510103197808083456', '13800000003', '成都市金牛区一环路北300号', '2008-09-10', '在职');

-- 插入车队数据
INSERT INTO fleet (fleet_code, fleet_name, captain_id, description) VALUES
('FLT001', '第一车队', 1, '负责城北片区公交运营'),
('FLT002', '第二车队', 2, '负责城南片区公交运营'),
('FLT003', '第三车队', 3, '负责城东片区公交运营');

-- 插入线路数据
INSERT INTO route (route_code, route_name, fleet_id, start_station, end_station, total_distance, ticket_price, status) VALUES
('101', '101路公交', 1, '火车北站', '天府广场', 12.5, 2.00, '运营中'),
('102', '102路公交', 1, '九里堤', '春熙路', 15.8, 2.00, '运营中'),
('201', '201路公交', 2, '火车南站', '天府软件园', 8.3, 2.00, '运营中'),
('202', '202路公交', 2, '华阳客运站', '世纪城', 10.2, 2.00, '运营中'),
('301', '301路公交', 3, '十里店', '成都东站', 6.5, 2.00, '运营中'),
('302', '302路公交', 3, '龙泉驿', '万年场', 18.6, 2.00, '运营中');

-- 插入更多员工数据（司机）
INSERT INTO employee (emp_code, name, gender, id_card, phone, address, hire_date, status) VALUES
('DRV001', '赵大勇', '男', '510104199001011001', '13900000001', '成都市成华区建设路1号', '2015-03-01', '在职'),
('DRV002', '钱小明', '男', '510105199102022002', '13900000002', '成都市锦江区东大街2号', '2016-05-15', '在职'),
('DRV003', '孙丽华', '女', '510106198803033003', '13900000003', '成都市武侯区科华北路3号', '2014-08-20', '在职'),
('DRV004', '李强', '男', '510107199204044004', '13900000004', '成都市青羊区金沙路4号', '2017-01-10', '在职'),
('DRV005', '周伟', '男', '510108198505055005', '13900000005', '成都市金牛区营门口5号', '2013-11-25', '在职'),
('DRV006', '吴芳', '女', '510109199306066006', '13900000006', '成都市高新区天府大道6号', '2018-04-08', '在职'),
('DRV007', '郑刚', '男', '510110198707077007', '13900000007', '成都市双流区广都路7号', '2015-07-12', '在职'),
('DRV008', '王磊', '男', '510111199408088008', '13900000008', '成都市天府新区华阳街8号', '2019-02-28', '在职'),
('DRV009', '冯静', '女', '510112198909099009', '13900000009', '成都市龙泉驿区龙泉街9号', '2016-10-05', '在职'),
('DRV010', '陈波', '男', '510113199010100010', '13900000010', '成都市新都区新都大道10号', '2017-06-18', '在职'),
('DRV011', '杨帆', '男', '510114198611110011', '13900000011', '成都市郫都区郫筒街11号', '2014-03-22', '在职'),
('DRV012', '黄涛', '男', '510115199212120012', '13900000012', '成都市青白江区凤凰大道12号', '2018-09-30', '在职'),
('DRV013', '许敏', '女', '510116198413130013', '13900000013', '成都市温江区柳城大道13号', '2012-12-12', '在职'),
('DRV014', '朱杰', '男', '510117199114140014', '13900000014', '成都市都江堰市都江堰大道14号', '2016-08-08', '在职'),
('DRV015', '林海', '男', '510118198815150015', '13900000015', '成都市彭州市天彭大道15号', '2015-05-05', '在职');

-- 插入司机数据
INSERT INTO driver (driver_id, license_no, license_type, license_expire_date, route_id, is_route_captain, driving_years) VALUES
(4, 'A3202015001', 'A3', '2027-03-01', 1, 1, 9),
(5, 'A3202016002', 'A3', '2028-05-15', 1, 0, 8),
(6, 'A3202014003', 'A3', '2026-08-20', 1, 0, 10),
(7, 'A3202017004', 'A3', '2029-01-10', 2, 1, 7),
(8, 'A3202013005', 'A3', '2025-11-25', 2, 0, 11),
(9, 'A3202018006', 'A3', '2030-04-08', 2, 0, 6),
(10, 'A3202015007', 'A3', '2027-07-12', 3, 1, 9),
(11, 'A3202019008', 'A3', '2031-02-28', 3, 0, 5),
(12, 'A3202016009', 'A3', '2028-10-05', 3, 0, 8),
(13, 'A3202017010', 'A3', '2029-06-18', 4, 1, 7),
(14, 'A3202014011', 'A3', '2026-03-22', 4, 0, 10),
(15, 'A3202018012', 'A3', '2030-09-30', 5, 1, 6),
(16, 'A3202012013', 'A3', '2024-12-12', 5, 0, 12),
(17, 'A3202016014', 'A3', '2028-08-08', 6, 1, 8),
(18, 'A3202015015', 'A3', '2027-05-05', 6, 0, 9);

-- 插入站点数据
INSERT INTO station (station_code, station_name, address, longitude, latitude, has_shelter) VALUES
('ST001', '火车北站', '成都市金牛区火车北站', 104.0718, 30.7032, 1),
('ST002', '人民北路', '成都市金牛区人民北路', 104.0665, 30.6895, 1),
('ST003', '文殊院', '成都市青羊区文殊院街', 104.0612, 30.6758, 1),
('ST004', '骡马市', '成都市青羊区骡马市街', 104.0560, 30.6621, 1),
('ST005', '天府广场', '成都市青羊区天府广场', 104.0657, 30.6575, 1),
('ST006', '九里堤', '成都市金牛区九里堤', 104.0320, 30.7125, 1),
('ST007', '营门口', '成都市金牛区营门口', 104.0285, 30.6890, 1),
('ST008', '抚琴', '成都市金牛区抚琴街', 104.0380, 30.6720, 1),
('ST009', '宽窄巷子', '成都市青羊区宽窄巷子', 104.0485, 30.6680, 1),
('ST010', '春熙路', '成都市锦江区春熙路', 104.0815, 30.6575, 1),
('ST011', '火车南站', '成都市武侯区火车南站', 104.0615, 30.6058, 1),
('ST012', '桐梓林', '成都市武侯区桐梓林', 104.0580, 30.6185, 1),
('ST013', '倪家桥', '成都市武侯区倪家桥', 104.0625, 30.6312, 1),
('ST014', '天府软件园', '成都市高新区天府软件园', 104.0685, 30.5450, 1),
('ST015', '华阳客运站', '成都市天府新区华阳', 104.0520, 30.5125, 1),
('ST016', '世纪城', '成都市高新区世纪城', 104.0685, 30.5680, 1),
('ST017', '十里店', '成都市成华区十里店', 104.1285, 30.6580, 1),
('ST018', '成都东站', '成都市成华区成都东站', 104.1385, 30.6285, 1),
('ST019', '龙泉驿', '成都市龙泉驿区', 104.2520, 30.5580, 1),
('ST020', '万年场', '成都市成华区万年场', 104.1125, 30.6480, 1);

-- 插入线路站点关联数据（示例：101路）
INSERT INTO route_station (route_id, station_id, sequence_no, direction, distance_from_start) VALUES
(1, 1, 1, '上行', 0.00),
(1, 2, 2, '上行', 2.50),
(1, 3, 3, '上行', 5.20),
(1, 4, 4, '上行', 8.30),
(1, 5, 5, '上行', 12.50),
(1, 5, 1, '下行', 0.00),
(1, 4, 2, '下行', 4.20),
(1, 3, 3, '下行', 7.30),
(1, 2, 4, '下行', 10.00),
(1, 1, 5, '下行', 12.50);

-- 插入车辆数据
INSERT INTO bus (plate_number, bus_code, model, brand, seats, purchase_date, route_id, status) VALUES
('川A10101', 'BUS101001', '纯电动公交车', '宇通', 35, '2020-01-15', 1, '运营中'),
('川A10102', 'BUS101002', '纯电动公交车', '宇通', 35, '2020-01-15', 1, '运营中'),
('川A10103', 'BUS101003', '纯电动公交车', '比亚迪', 38, '2021-06-20', 1, '运营中'),
('川A10201', 'BUS102001', '纯电动公交车', '宇通', 35, '2019-08-10', 2, '运营中'),
('川A10202', 'BUS102002', '纯电动公交车', '比亚迪', 38, '2021-03-25', 2, '运营中'),
('川A10203', 'BUS102003', '混合动力公交车', '金龙', 40, '2018-11-05', 2, '维修中'),
('川A20101', 'BUS201001', '纯电动公交车', '宇通', 35, '2020-05-18', 3, '运营中'),
('川A20102', 'BUS201002', '纯电动公交车', '比亚迪', 38, '2022-01-10', 3, '运营中'),
('川A20201', 'BUS202001', '纯电动公交车', '宇通', 35, '2019-12-20', 4, '运营中'),
('川A20202', 'BUS202002', '纯电动公交车', '比亚迪', 38, '2021-07-08', 4, '运营中'),
('川A30101', 'BUS301001', '纯电动公交车', '宇通', 35, '2020-09-12', 5, '运营中'),
('川A30102', 'BUS301002', '纯电动公交车', '金龙', 40, '2022-04-22', 5, '运营中'),
('川A30201', 'BUS302001', '混合动力公交车', '金龙', 40, '2018-06-15', 6, '运营中'),
('川A30202', 'BUS302002', '纯电动公交车', '比亚迪', 38, '2021-11-30', 6, '运营中');

-- 插入违章记录测试数据
INSERT INTO violation_record (driver_id, bus_id, fleet_id, route_id, station_id, violation_type_id, violation_time, violation_location, recorded_by, remarks, status) VALUES
(5, 1, 1, 1, 3, 1, '2025-11-15 08:30:00', '文殊院路口', 4, '早高峰闯红灯', '已确认'),
(5, 2, 1, 1, 4, 2, '2025-11-18 17:45:00', '骡马市斑马线', 1, '未礼让行人', '待处理'),
(6, 3, 1, 1, 2, 3, '2025-11-20 09:15:00', '人民北路', 4, '实线变道', '已确认'),
(8, 4, 1, 2, 7, 4, '2025-11-22 14:20:00', '营门口公交站', 7, '超时停车', '待处理'),
(9, 5, 1, 2, 9, 7, '2025-11-25 11:00:00', '宽窄巷子附近', 1, '行车中接打电话', '已确认'),
(11, 7, 2, 3, 12, 1, '2025-11-16 07:50:00', '桐梓林路口', 10, '闯红灯', '已确认'),
(12, 8, 2, 3, 13, 5, '2025-11-19 16:30:00', '倪家桥路段', 2, '超速20%', '待处理'),
(13, 9, 2, 4, 15, 2, '2025-11-21 08:45:00', '华阳客运站', 13, '未礼让斑马线', '已确认'),
(15, 11, 3, 5, 17, 3, '2025-11-17 10:30:00', '十里店路段', 15, '压双黄线', '已确认'),
(16, 12, 3, 5, 18, 8, '2025-11-23 15:00:00', '成都东站', 3, '未系安全带', '待处理'),
(17, 13, 3, 6, 19, 4, '2025-11-24 12:15:00', '龙泉驿站点', 17, '违规停车上下客', '已确认'),
(18, 14, 3, 6, 20, 9, '2025-11-26 09:30:00', '万年场路口', 3, '变道未打转向灯', '待处理');

-- ============================================================
-- 完成提示
-- ============================================================
SELECT '公交安全管理系统数据库创建完成！' AS message;
