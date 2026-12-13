# Lab 1 – Tạo các cấu trúc cơ bản của cơ sở dữ liệu

## Mục tiêu và nhiệm vụ

Rèn kỹ năng tạo các thành phần cấu trúc cơ bản của một cơ sở dữ liệu (CSDL) trong **PostgreSQL**.

Nhiệm vụ (quy ước đặt tên theo mẫu `<nhóm>_<số sinh viên>` = `n3247_22`):

1. Kết nối tới CSDL bằng `psql`;
2. Tạo CSDL `n3247_22`;
3. Tạo schema `n3247_22_schema_lab1`;
4. Tạo bảng rỗng ở schema mặc định và ở schema mới;
5. Tạo bảng `table_i5` với nhiều kiểu dữ liệu;
6. Tạo bảng có thuộc tính với giá trị mặc định (DEFAULT);
7–9. Tạo **composite type**, **enum**, **domain**;
10. Tạo **sequence** (1000, 999, … bước −1);
11–14. Tạo các loại **index**: đơn, hợp, theo biểu thức, một phần (partial);
15–18. Tạo bảng với ràng buộc **NOT NULL**, **UNIQUE**, **PRIMARY KEY**, **CHECK**;
19. Tạo **view**.

## Môi trường thực hiện

| Thành phần | Giá trị |
|---|---|
| Hệ QTCSDL | PostgreSQL 16 |
| Hệ điều hành | Kali/Debian Linux |
| Client | `psql` |
| Mã nguồn | `sql/lab1.sql` |

> **Kiểm chứng:** toàn bộ `sql/lab1.sql` (đã sửa lỗi, xem mục cuối) được **chạy lại trên PostgreSQL 16** không lỗi; các ràng buộc CHECK và DOMAIN đã được kiểm thử là chặn đúng dữ liệu không hợp lệ.

## 1. Kết nối và tạo CSDL

```bash
sudo systemctl enable --now postgresql.service
sudo su postgres -c psql
```

![Hình 1 – Kết nối tới PostgreSQL bằng psql](images/fig01_connect.png)

*Hình 1 – Kết nối tới PostgreSQL bằng psql*

```sql
CREATE DATABASE n3247_22;
\c n3247_22
```

![Hình 2 – Tạo CSDL n3247_22](images/fig02_create_db.png)

*Hình 2 – Tạo CSDL n3247_22*

## 2. Schema và bảng

```sql
CREATE SCHEMA n3247_22_schema_lab1;
```

![Hình 3 – Tạo schema](images/fig03_schema.png)

*Hình 3 – Tạo schema*

```sql
CREATE TABLE n3247_22_tbl1();                              -- schema mặc định public
CREATE TABLE n3247_22_schema_lab1.n3247_22_tbl2();         -- schema mới
```

![Hình 4 – Tạo hai bảng rỗng](images/fig04_tables.png)

*Hình 4 – Tạo hai bảng rỗng*

Bảng `table_i5` với nhiều kiểu dữ liệu (int, varchar, char, timestamp, date, **bytea**):

```sql
CREATE TABLE n3247_22_schema_lab1.n3247_22_table_i5(
    id int, fullName varchar, country char,
    testing timestamp, dateOfBirth date, files bytea
);
```

![Hình 5 – Cấu trúc bảng table_i5](images/fig05_table_i5.png)

*Hình 5 – Cấu trúc bảng table_i5*

Bảng `table_i6` với cột có **giá trị mặc định** (`number integer DEFAULT 0`) và cột kiểu `interval`.

## 3. Composite type, enum, domain

```sql
CREATE TYPE n3247_22_schema_lab1.n3247_22_type AS (
    oldprice real, newprice real, dateofbirth date, files bytea
);
CREATE TYPE n3247_22_schema_lab1.n3247_22_enum AS ENUM ('big', 'medium', 'small');
CREATE DOMAIN n3247_22_schema_lab1.n3247_22_domain AS integer
    CHECK (VALUE >= 100 AND VALUE <= 999);
```

![Hình 6 – Composite type](images/fig06_composite_type.png)

*Hình 6 – Composite type*

![Hình 7 – Kiểu enum](images/fig07_enum.png)

*Hình 7 – Kiểu enum*

![Hình 8 – Domain (chỉ nhận số 3 chữ số)](images/fig08_domain.png)

*Hình 8 – Domain (chỉ nhận số 3 chữ số)*

## 4. Sequence

```sql
CREATE SEQUENCE n3247_22_schema_lab1.n3247_22_seq AS integer
    INCREMENT -1 MINVALUE 1 MAXVALUE 1000 START 1000;
SELECT nextval('n3247_22_schema_lab1.n3247_22_seq');   -- 1000, 999, 998, ...
```

![Hình 9 – Sequence giảm dần](images/fig09_sequence.png)

*Hình 9 – Sequence giảm dần*

> **Sửa so với bản gốc:** sequence giảm dần (`INCREMENT -1`) cần **MINVALUE** rõ ràng để biết điểm dừng; bản gốc không khai báo nên sequence sẽ chạy tới giá trị nhỏ nhất của kiểu `integer`. Đã thêm `MINVALUE 1`.

## 5. Các loại index

```sql
CREATE INDEX n3247_22_idx1 ON ...table_i5(id);                       -- đơn
CREATE INDEX n3247_22_idx2 ON ...table_i5(id, dateofbirth);          -- hợp
CREATE INDEX n3247_22_idx3 ON ...table_i5(mod(id, 10));              -- theo biểu thức
CREATE INDEX n3247_22_idx4 ON ...table_i5(id) WHERE (id >= 100 AND id <= 1000);  -- một phần
```

- **Index đơn**: tăng tốc tìm kiếm theo một cột;
- **Index hợp**: theo nhiều cột, hữu ích khi lọc/sắp xếp đồng thời;
- **Index theo biểu thức**: đánh index trên kết quả hàm (`mod(id,10)`);
- **Index một phần**: chỉ đánh index các dòng thỏa điều kiện, tiết kiệm không gian.

## 6. Ràng buộc toàn vẹn

```sql
-- NOT NULL
country char NOT NULL
-- UNIQUE
id int UNIQUE, country char UNIQUE
-- PRIMARY KEY
id int PRIMARY KEY
-- CHECK: fullname phải chứa ký tự 'a'
CHECK (strpos(fullname, 'a') > 0)
```

> **Sửa lỗi quan trọng so với bản gốc:** bản gốc viết `CHECK (strpos('a', fullname) > 0)`. Hàm `strpos(string, substring)` tìm vị trí của **substring trong string**, nên `strpos('a', fullname)` lại đi tìm cả chuỗi `fullname` bên trong chuỗi `'a'` — luôn trả 0 với tên dài hơn 1 ký tự, khiến **mọi** dòng bị từ chối. Thứ tự đúng là `strpos(fullname, 'a')`. Đã kiểm thử: chèn `fullname = 'Ivan'` (có 'a') **thành công**, chèn `'Behm'` (không có 'a') **bị chặn** đúng như yêu cầu.

## 7. View

```sql
CREATE VIEW n3247_22_schema_lab1.n3247_22_view AS
    SELECT fullname, dateofbirth
    FROM n3247_22_schema_lab1.n3247_22_table_i5;
```

![Hình 10 – View chỉ gồm cột varchar và date](images/fig10_view.png)

*Hình 10 – View chỉ gồm cột varchar và date*

## 8. Các lỗi đã sửa (tổng hợp)

- `CHECK (strpos('a', fullname) > 0)` → `strpos(fullname, 'a')` (đảo tham số — lỗi logic nghiêm trọng);
- Gõ nhầm tên schema/bảng trong bản gốc: `n3237_22_table_i6` → `n3247_22_table_i6`, `n32471_22_schema_lab1` → `n3247_22_schema_lab1` (nếu không sửa sẽ lỗi "schema does not exist");
- Thêm `MINVALUE` cho sequence giảm dần.

## Kết luận

Đã tạo đầy đủ các cấu trúc cơ bản của CSDL trong PostgreSQL: database, schema, bảng với nhiều kiểu dữ liệu, kiểu dữ liệu tự định nghĩa (composite, enum, domain), sequence, bốn loại index và các ràng buộc toàn vẹn (NOT NULL, UNIQUE, PRIMARY KEY, CHECK), cùng view. Toàn bộ script đã được chạy kiểm chứng trên PostgreSQL 16; các lỗi của bản gốc (hàm `strpos` đảo tham số, gõ nhầm tên đối tượng, thiếu `MINVALUE`) đã được phát hiện và sửa. Qua bài nắm được cú pháp DDL và vai trò của từng loại ràng buộc, index trong việc bảo đảm toàn vẹn và hiệu năng của CSDL.
