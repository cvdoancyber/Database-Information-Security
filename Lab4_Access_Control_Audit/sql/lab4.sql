-- Lab 4 – Kiểm soát truy cập và hệ thống audit (PostgreSQL)
-- Chạy trên CSDL n3247_22_lab4

-- ===== Nhiệm vụ 1: chuẩn bị bảng =====
CREATE TABLE foreign_students (
    id bigserial PRIMARY KEY, name varchar(30), age int, country varchar(30)
);
INSERT INTO foreign_students (name, age, country) VALUES
    ('Doan', 22, 'VietNam'), ('DamThuong', 20, 'VietNam'),
    ('Rikaono', 22, 'Japan'), ('Aibeili', 22, 'China');

CREATE TABLE foreign_students2 (id bigserial PRIMARY KEY, point int);
INSERT INTO foreign_students2 (point) VALUES (88), (75), (90), (100);

-- ===== Nhiệm vụ 2: tạo người dùng và cấp quyền =====
CREATE USER user1 WITH PASSWORD 'pass1';
CREATE USER user2 WITH PASSWORD 'pass2';
CREATE USER user3 WITH PASSWORD 'pass3';

GRANT ALL ON foreign_students TO user1;                              -- toàn quyền
GRANT INSERT, SELECT, UPDATE ON foreign_students TO user2;           -- insert/select/update
GRANT DELETE ON foreign_students TO user3 WITH GRANT OPTION;         -- delete, được cấp lại
\dp foreign_students

-- ===== Nhiệm vụ 3: user3 cấp quyền delete cho user4 =====
CREATE USER user4 WITH PASSWORD 'pass4';
SET ROLE user3;
GRANT DELETE ON foreign_students TO user4;   -- user3 cấp lại (nhờ WITH GRANT OPTION)
RESET ROLE;
\dp foreign_students

-- ===== Nhiệm vụ 4: thu hồi toàn bộ quyền =====
REVOKE ALL ON foreign_students FROM user1;
REVOKE INSERT, SELECT, UPDATE ON foreign_students FROM user2;
REVOKE DELETE ON foreign_students FROM user3 CASCADE;   -- CASCADE thu hồi cả quyền user3 đã cấp cho user4
\dp foreign_students

-- ===== Nhiệm vụ 5: sub-schema riêng cho mỗi người dùng =====
CREATE SCHEMA subschema_u1 AUTHORIZATION user1;
CREATE SCHEMA subschema_u2 AUTHORIZATION user2;
CREATE TABLE subschema_u1.point1 (name text, point int);
CREATE TABLE subschema_u2.point2 (name text, point int);
-- user1 chỉ thấy bảng trong sub-schema của mình (không truy cập được subschema_u2)

-- ===== Nhiệm vụ 6: view ghép cột từ nhiều bảng + hạn chế truy cập =====
CREATE VIEW student_info AS
    SELECT s.id, s.age, s.name, s2.point
    FROM foreign_students s, foreign_students2 s2
    WHERE s.id = s2.id;
GRANT SELECT ON student_info TO user1;
REVOKE ALL ON student_info FROM user1;    -- hạn chế: user1 không còn xem được view
-- SET ROLE user1; SELECT * FROM student_info;  -> ERROR: permission denied for view student_info

-- ===== Nhiệm vụ 7: Row-Level Security theo người dùng hiện tại =====
GRANT SELECT ON foreign_students2 TO user1;
ALTER TABLE foreign_students2 ENABLE ROW LEVEL SECURITY;
CREATE POLICY lvl_pol ON foreign_students2 FOR SELECT TO user1 USING (point >= 90);
-- SET ROLE user1; SELECT * FROM foreign_students2;  -> chỉ thấy các dòng point >= 90

-- ===== Nhiệm vụ 8: trigger audit ghi log INSERT/UPDATE/DELETE =====
CREATE TABLE point_table (id int, point int);
CREATE TABLE log_table (query text, id int, point int);

CREATE OR REPLACE FUNCTION logfunc() RETURNS TRIGGER AS $$
BEGIN
    IF TG_NAME = 'logfunc' THEN
        IF TG_OP IN ('INSERT', 'UPDATE') THEN
            RAISE NOTICE '% trigger function detected % sql query', TG_NAME, TG_OP;
            INSERT INTO log_table VALUES (TG_OP, NEW.id, NEW.point);
            RETURN NEW;
        END IF;
        IF TG_OP = 'DELETE' THEN
            RAISE NOTICE '% trigger function detected % sql query', TG_NAME, TG_OP;
            INSERT INTO log_table VALUES (TG_OP, OLD.id, OLD.point);
            RETURN OLD;
        END IF;
    END IF;
END $$ LANGUAGE plpgsql;

CREATE TRIGGER logfunc AFTER INSERT OR UPDATE OR DELETE ON point_table
    FOR EACH ROW EXECUTE PROCEDURE logfunc();

INSERT INTO point_table VALUES (1, 84);
INSERT INTO point_table VALUES (2, 98);
INSERT INTO point_table VALUES (3, 75);
UPDATE point_table SET point = 99 WHERE id = 2;
DELETE FROM point_table WHERE id = 1;
SELECT * FROM log_table;
