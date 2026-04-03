-- 为违章记录表添加视频URL字段 (openGauss版)
-- 注意：bus_safety_system.sql 已包含 video_url 字段，此脚本仅用于已有表的升级

-- 添加视频URL字段（如果不存在）
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_name = 'violation_record' AND column_name = 'video_url'
    ) THEN
        ALTER TABLE violation_record ADD COLUMN video_url VARCHAR(500);
        COMMENT ON COLUMN violation_record.video_url IS '违章视频URL';
    END IF;
END $$;

SELECT '已确认 video_url 字段存在于 violation_record 表' AS result;
