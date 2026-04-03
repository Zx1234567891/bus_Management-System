-- 插入测试数据脚本 (openGauss版)
-- 注意：此脚本使用的表结构与主建库脚本不同（violation而非violation_record），
-- 仅作为参考/旧数据兼容，实际测试数据已在 bus_safety_system.sql 中插入。

-- 插入测试违章记录（近30天）到 violation_record 表
INSERT INTO violation_record (driver_id, bus_id, fleet_id, route_id, station_id, violation_type_id, violation_time, violation_location, recorded_by, status, remarks) VALUES
(5, 1, 1, 1, 1, 1, CURRENT_DATE - INTERVAL '1 day' + TIME '08:30:00', '成都市一环路', 4, '已确认', '超速行驶'),
(6, 2, 1, 1, 2, 2, CURRENT_DATE - INTERVAL '2 days' + TIME '09:15:00', '成都市二环路', 4, '已确认', '闯红灯'),
(8, 4, 1, 2, 7, 3, CURRENT_DATE - INTERVAL '3 days' + TIME '10:00:00', '成都市三环路', 7, '待处理', '违规变道'),
(5, 1, 1, 1, 1, 4, CURRENT_DATE - INTERVAL '5 days' + TIME '11:00:00', '成都市四环路', 4, '已确认', '不按规定车道行驶'),
(9, 5, 1, 2, 9, 1, CURRENT_DATE - INTERVAL '7 days' + TIME '14:00:00', '成都市天府大道', 7, '已确认', '超速行驶'),
(11, 7, 2, 3, 12, 5, CURRENT_DATE - INTERVAL '8 days' + TIME '15:30:00', '成都市人民南路', 10, '待处理', '违规停车'),
(6, 2, 1, 1, 2, 6, CURRENT_DATE - INTERVAL '10 days' + TIME '08:00:00', '成都市武侯大道', 4, '已确认', '未系安全带'),
(12, 8, 2, 3, 13, 1, CURRENT_DATE - INTERVAL '12 days' + TIME '16:30:00', '成都市锦江大道', 10, '已确认', '超速行驶'),
(8, 4, 1, 2, 7, 2, CURRENT_DATE - INTERVAL '14 days' + TIME '09:45:00', '成都市青羊大道', 7, '已确认', '闯红灯'),
(14, 9, 2, 4, 15, 7, CURRENT_DATE - INTERVAL '15 days' + TIME '07:30:00', '成都市金牛大道', 13, '待处理', '接打电话'),
(5, 1, 1, 1, 1, 3, CURRENT_DATE - INTERVAL '18 days' + TIME '10:30:00', '成都市成华大道', 4, '已确认', '违规变道'),
(16, 12, 3, 5, 18, 1, CURRENT_DATE - INTERVAL '20 days' + TIME '13:00:00', '成都市高新大道', 15, '已确认', '超速行驶'),
(9, 5, 1, 2, 9, 8, CURRENT_DATE - INTERVAL '22 days' + TIME '11:15:00', '成都市天府二街', 7, '已确认', '未系安全带'),
(6, 2, 1, 1, 2, 1, CURRENT_DATE - INTERVAL '25 days' + TIME '14:30:00', '成都市剑南大道', 4, '待处理', '超速行驶'),
(18, 14, 3, 6, 20, 2, CURRENT_DATE - INTERVAL '28 days' + TIME '16:00:00', '成都市世纪城', 17, '已确认', '闯红灯');

SELECT '测试数据插入完成！' AS message;
SELECT COUNT(*) AS total_violations FROM violation_record;
