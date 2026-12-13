-- Lab 3 – Hàm và trigger trong CSDL (PL/pgSQL, PostgreSQL)
-- Dùng bảng students (có cột student_point) từ Lab 2.

-- ============ Nhiệm vụ 1: hàm tổng hợp cập nhật bảng khác ============
CREATE TABLE average (avg_point real);
INSERT INTO average VALUES (0);

CREATE OR REPLACE FUNCTION avg_value() RETURNS real AS $$
DECLARE avg_p real;
BEGIN
    avg_p := (SELECT avg(student_point) FROM students);
    UPDATE average SET avg_point = avg_p;
    RETURN avg_p;
END $$ LANGUAGE plpgsql;

SELECT * FROM avg_value();   -- 81.4, đồng thời cập nhật bảng average

-- ============ Nhiệm vụ 2: trigger tự động chạy nhiệm vụ 1 khi INSERT ============
CREATE OR REPLACE FUNCTION trigger_update_avgvalue() RETURNS trigger AS $$
DECLARE avg_p real;
BEGIN
    IF NEW.student_point > 60 THEN
        avg_p := (SELECT avg(student_point) FROM students);
        UPDATE average SET avg_point = avg_p;
    END IF;
    RETURN NEW;
END $$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_keep_avgvalue
    AFTER INSERT OR UPDATE ON students
    FOR EACH ROW EXECUTE PROCEDURE trigger_update_avgvalue();

-- kiểm tra: thêm/sửa bản ghi -> average tự cập nhật
INSERT INTO students VALUES (2, 'student_2', 'group_1', 95);
SELECT * FROM average;       -- 83.67
UPDATE students SET student_point = 74 WHERE id_student = 2;
SELECT * FROM average;       -- 80.17

-- ============ Nhiệm vụ 3: trigger chèn vào bảng theo ngày ============
CREATE TABLE room (id INT PRIMARY KEY, length INT, width INT, height INT, time DATE);

CREATE OR REPLACE FUNCTION check_time_room() RETURNS TRIGGER AS $$
BEGIN
    -- tạo bảng con theo ngày (date_YYYY_MM_DD) nếu chưa có, rồi chèn bản ghi vào đó
    EXECUTE 'CREATE TABLE IF NOT EXISTS date_' || TO_CHAR(NEW.time, 'YYYY_MM_DD') ||
            ' (id INT PRIMARY KEY, length INT, width INT, height INT)';
    EXECUTE 'INSERT INTO date_' || TO_CHAR(NEW.time, 'YYYY_MM_DD') ||
            ' (id, length, width, height) VALUES ($1, $2, $3, $4)'
            USING NEW.id, NEW.length, NEW.width, NEW.height;
    RETURN NEW;
END $$ LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER trigger_check_room
    AFTER INSERT OR UPDATE ON room
    FOR EACH ROW EXECUTE PROCEDURE check_time_room();

INSERT INTO room VALUES (1, 10, 5, 3, DATE '2024-11-20');
INSERT INTO room VALUES (2, 12, 6, 3, DATE '2024-11-21');

-- ============ Nhiệm vụ 4: trigger thay thế giá trị theo từ điển ============
CREATE TABLE dictionary (id INT PRIMARY KEY, english VARCHAR(100), russian VARCHAR(100));
INSERT INTO dictionary VALUES (1, 'table', 'стол'), (2, 'school', 'школа'),
                              (3, 'teacher', 'учитель'), (4, 'pen', 'ручка');

CREATE TABLE russian_to_english (id BIGSERIAL PRIMARY KEY, word VARCHAR(100));

CREATE OR REPLACE FUNCTION translate_word() RETURNS trigger AS $$
BEGIN
    IF NEW.word IN (SELECT russian FROM dictionary) THEN
        NEW.word = (SELECT english FROM dictionary WHERE dictionary.russian = NEW.word);
    END IF;
    RETURN NEW;
END $$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_translate_word
    BEFORE INSERT ON russian_to_english
    FOR EACH ROW EXECUTE PROCEDURE translate_word();

INSERT INTO russian_to_english (word) VALUES ('школа');   -- -> 'school'
INSERT INTO russian_to_english (word) VALUES ('ручка');   -- -> 'pen'
SELECT * FROM russian_to_english;

-- ============ Nhiệm vụ 5: thủ tục tổng theo tỉ lệ vàng ============
CREATE TABLE student_point (id BIGSERIAL PRIMARY KEY, point INT);
INSERT INTO student_point (point) VALUES (78), (93), (65), (96), (74), (95), (67);

CREATE OR REPLACE FUNCTION total() RETURNS INT AS $$
DECLARE
    sum_ INT;
    count_ INT;
    gold_index INT;
BEGIN
    SELECT COUNT(*) INTO count_ FROM student_point;
    gold_index := ROUND(count_ * 0.618);          -- vị trí tỉ lệ vàng
    SELECT SUM(point) INTO sum_ FROM student_point
        WHERE id = 1 OR id = count_ OR id = gold_index;  -- đầu, cuối, tỉ lệ vàng
    RETURN sum_;
END $$ LANGUAGE plpgsql;

SELECT total();   -- 78 + 67 + 96 = 241
