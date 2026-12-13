-- Lab 2 – Thao tác dữ liệu bằng SQL (DML) trên PostgreSQL

-- (1) Tạo bảng và nạp dữ liệu (mỗi bảng >= 5 bản ghi)
CREATE TABLE works(
    id_work      int PRIMARY KEY,
    work_name    varchar(20) NOT NULL,
    student_name varchar NOT NULL
);
CREATE TABLE students(
    id_student    int PRIMARY KEY,
    student_name  varchar NOT NULL,
    student_group varchar(20) NOT NULL
);

INSERT INTO students VALUES (1, 'student_1', 'group_1');
INSERT INTO students VALUES (2, 'student_2', 'group_3');
INSERT INTO students VALUES (3, 'student_3', 'group_3');
INSERT INTO students VALUES (4, 'student_4', 'group_2');
INSERT INTO students VALUES (5, 'student_5', 'group_4');
INSERT INTO students VALUES (6, 'student_6', 'group_2');

INSERT INTO works VALUES (1, 'work_1', 'student_1');
INSERT INTO works VALUES (2, 'work_2', 'student_1');
INSERT INTO works VALUES (3, 'work_3', 'student_4');
INSERT INTO works VALUES (4, 'work_4', 'student_2');
INSERT INTO works VALUES (5, 'work_5', 'student_2');
INSERT INTO works VALUES (6, 'work_6', 'student_3');

-- (2) UPDATE một bảng dựa trên bản ghi của bảng khác
UPDATE works SET student_name = (SELECT student_name FROM students WHERE id_student = 4) WHERE id_work = 5;
UPDATE works SET student_name = (SELECT student_name FROM students WHERE id_student = 1) WHERE id_work = 6;

-- (3) DELETE dựa trên thông tin từ bảng khác
DELETE FROM students USING works
    WHERE students.student_name = works.student_name AND works.id_work = 4;  -- xóa student_2

-- (4) Chỉ hiển thị một phần cột
SELECT id_student, student_name FROM students;

-- (5) Hiển thị vài bản ghi theo điều kiện
SELECT * FROM works WHERE id_work < 4;

-- (6) Tích Descartes (Cartesian product) của hai bảng — dùng CROSS JOIN
SELECT * FROM works CROSS JOIN students;

-- (7) Lấy bản ghi của bảng này theo điều kiện nằm ở bảng khác (subquery)
SELECT * FROM students WHERE student_name IN (SELECT student_name FROM works);

-- (8) Hàm tổng hợp
ALTER TABLE students ADD student_point int;
UPDATE students SET student_point = 64  WHERE student_name = 'student_1';
UPDATE students SET student_point = 99  WHERE student_name = 'student_3';
UPDATE students SET student_point = 75  WHERE student_name = 'student_4';
UPDATE students SET student_point = 100 WHERE student_name = 'student_5';
UPDATE students SET student_point = 69  WHERE student_name = 'student_6';
SELECT sum(student_point), avg(student_point), min(student_point), max(student_point) FROM students;

-- (9) Sắp xếp giảm dần
SELECT * FROM students ORDER BY student_point DESC;

-- (10) Sắp xếp tăng dần, giới hạn số dòng
SELECT * FROM students ORDER BY student_point LIMIT 3;

-- (11) Nhóm theo một cột (GROUP BY)
SELECT student_name, count(student_name) FROM works GROUP BY student_name;

-- (12) Truy vấn mà biểu thức bảng là một truy vấn khác (CTE / subquery)
WITH good_students AS (
    SELECT student_name, count(student_name) AS cnt FROM works GROUP BY student_name
),
top_students AS (
    SELECT student_name FROM good_students WHERE cnt > 1
)
SELECT * FROM works WHERE student_name IN (SELECT student_name FROM top_students);
