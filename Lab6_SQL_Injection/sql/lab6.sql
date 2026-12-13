-- Lab 6 – SQL injection: phát hiện và PHÒNG CHỐNG (PostgreSQL)
-- Chạy trên CSDL n3247_22_lab6

-- ===== Nhiệm vụ 1: kẻ tấn công dò số cột của bảng (khi UNION) =====
CREATE TABLE students (id BIGSERIAL PRIMARY KEY, name VARCHAR(30), age INT, country VARCHAR(50));
INSERT INTO students (name, age, country) VALUES
    ('huan', 23, 'VietNam'), ('Yulianna', 21, 'Russia'), ('Zhao Lu Si', 22, 'China');

CREATE TABLE count_column (value int);

-- Phép UNION đòi hỏi hai truy vấn có CÙNG số cột. Lợi dụng information_schema.columns
-- có thể biết số cột của bảng students (ở đây = 4):
SELECT value FROM count_column
UNION
SELECT count(column_name) FROM information_schema.columns WHERE table_name = 'students';  -- 4

-- ===== Nhiệm vụ 2: lấy cấu trúc CSDL (tên cột, kiểu) =====
SELECT column_name, data_type FROM information_schema.columns WHERE table_name = 'students';
-- country | character varying
-- id      | bigint
-- age     | integer
-- name    | character varying

-- ===== Chuẩn bị cho nhiệm vụ 3: bảng đăng nhập =====
CREATE TABLE info_user (id BIGSERIAL, username VARCHAR(20), password VARCHAR(20));
INSERT INTO info_user (username, password) VALUES ('user1', 'passworduser1'), ('user2', 'passworduser2');
SELECT * FROM info_user;
