-- Lab 1 – Tạo các cấu trúc cơ bản của CSDL (PostgreSQL)
-- Quy ước đặt tên: <nhóm>_<số sinh viên> = n3247_22

-- (2) Tạo CSDL (chạy khi đang kết nối tới một CSDL khác, ví dụ postgres)
CREATE DATABASE n3247_22;
\c n3247_22

-- (3) Tạo schema
CREATE SCHEMA n3247_22_schema_lab1;

-- (4) Tạo bảng rỗng ở schema mặc định (public) và ở schema vừa tạo
CREATE TABLE n3247_22_tbl1();
CREATE TABLE n3247_22_schema_lab1.n3247_22_tbl2();

-- (5) Bảng chính với nhiều kiểu dữ liệu
CREATE TABLE n3247_22_schema_lab1.n3247_22_table_i5(
    id         int,
    fullName   varchar,
    country    char,
    testing    timestamp,
    dateOfBirth date,
    files      bytea
);

-- (6) Bảng có thuộc tính với giá trị mặc định
CREATE TABLE n3247_22_schema_lab1.n3247_22_table_i6(
    number     integer DEFAULT 0,
    livestream interval
);

-- (7) Kiểu hợp thành (composite type)
CREATE TYPE n3247_22_schema_lab1.n3247_22_type AS (
    oldprice    real,
    newprice    real,
    dateofbirth date,
    files       bytea
);

-- (8) Kiểu liệt kê (enum)
CREATE TYPE n3247_22_schema_lab1.n3247_22_enum AS ENUM ('big', 'medium', 'small');

-- (9) Domain: chỉ nhận số nguyên 3 chữ số (100..999)
CREATE DOMAIN n3247_22_schema_lab1.n3247_22_domain AS integer
    CHECK (VALUE >= 100 AND VALUE <= 999);

-- (10) Sequence: 1000, 999, 998, ... (bước -1)
CREATE SEQUENCE n3247_22_schema_lab1.n3247_22_seq AS integer
    INCREMENT -1
    MINVALUE 1
    MAXVALUE 1000
    START 1000;
SELECT nextval('n3247_22_schema_lab1.n3247_22_seq');   -- 1000
SELECT nextval('n3247_22_schema_lab1.n3247_22_seq');   -- 999

-- (11) Index đơn theo cột integer
CREATE INDEX n3247_22_idx1 ON n3247_22_schema_lab1.n3247_22_table_i5(id);

-- (12) Index hợp (composite)
CREATE INDEX n3247_22_idx2 ON n3247_22_schema_lab1.n3247_22_table_i5(id, dateofbirth);

-- (13) Index theo biểu thức
CREATE INDEX n3247_22_idx3 ON n3247_22_schema_lab1.n3247_22_table_i5(mod(id, 10));

-- (14) Index một phần (partial)
CREATE INDEX n3247_22_idx4 ON n3247_22_schema_lab1.n3247_22_table_i5(id)
    WHERE (id >= 100 AND id <= 1000);

-- (15) Ràng buộc NOT NULL trên cột char
CREATE TABLE n3247_22_schema_lab1.n3247_22_notnull(
    id int, fullname varchar, country char NOT NULL,
    testing timestamp, dateofbirth date, files bytea
);

-- (16) Ràng buộc UNIQUE
CREATE TABLE n3247_22_schema_lab1.n3247_22_unique(
    id int UNIQUE, fullname varchar, country char UNIQUE,
    testing timestamp, dateofbirth date, files bytea
);

-- (17) Ràng buộc PRIMARY KEY
CREATE TABLE n3247_22_schema_lab1.n3247_22_pk(
    id int PRIMARY KEY, fullname varchar, country char,
    testing timestamp, dateofbirth date, files bytea
);

-- (18) Ràng buộc CHECK: fullname phải chứa ký tự 'a'
CREATE TABLE n3247_22_schema_lab1.n3247_22_check(
    id int,
    fullname varchar,
    CHECK (strpos(fullname, 'a') > 0),
    country char, testing timestamp, dateofbirth date, files bytea
);

-- (19) View: chỉ các cột kiểu varchar và date của bảng (5)
CREATE VIEW n3247_22_schema_lab1.n3247_22_view AS
    SELECT fullname, dateofbirth
    FROM n3247_22_schema_lab1.n3247_22_table_i5;
