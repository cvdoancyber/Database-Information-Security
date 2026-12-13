# Lab 2 – Thao tác dữ liệu trong CSDL bằng SQL (DML)

## Mục tiêu và nhiệm vụ

Rèn kỹ năng thao tác dữ liệu (Data Manipulation Language) trong PostgreSQL: thêm, sửa, xóa và truy vấn dữ liệu.

Nhiệm vụ:

1. Nạp dữ liệu bằng **INSERT** (mỗi bảng ≥ 5 bản ghi);
2. **UPDATE** bản ghi của một bảng dựa trên bản ghi của bảng khác (có quan hệ);
3. **DELETE** bản ghi dựa trên thông tin ở bảng khác;
4. Hiển thị một phần cột;
5. Hiển thị bản ghi theo điều kiện;
6. Tích Descartes (Cartesian product) của hai bảng;
7. Lấy bản ghi theo điều kiện nằm ở bảng khác;
8. Áp dụng hàm tổng hợp (sum, avg, min, max);
9. Sắp xếp giảm dần;
10. Sắp xếp tăng dần có giới hạn số dòng;
11. Nhóm theo một cột (GROUP BY);
12. Truy vấn mà biểu thức bảng là một truy vấn khác (subquery/CTE).

## Môi trường thực hiện

| Thành phần | Giá trị |
|---|---|
| Hệ QTCSDL | PostgreSQL 16 |
| CSDL | `n3247_22` |
| Bảng | `works(id_work, work_name, student_name)`, `students(id_student, student_name, student_group)` |
| Mã nguồn | `sql/lab2.sql` |

> **Kiểm chứng:** toàn bộ `sql/lab2.sql` được **chạy lại trên PostgreSQL 16** không lỗi; kết quả hàm tổng hợp (sum = 407, avg = 81.4, min = 64, max = 100) và GROUP BY trùng khớp với ảnh chụp trong báo cáo.

## 1. INSERT – nạp dữ liệu

```sql
INSERT INTO students VALUES (1, 'student_1', 'group_1');
...
INSERT INTO works VALUES (1, 'work_1', 'student_1');
```

![Hình 1 – Nạp dữ liệu bằng INSERT](images/fig01_insert.png)

*Hình 1 – Nạp dữ liệu bằng INSERT*

## 2. UPDATE theo bảng khác

```sql
UPDATE works SET student_name = (SELECT student_name FROM students WHERE id_student = 4) WHERE id_work = 5;
```

![Hình 2 – UPDATE bảng works theo students](images/fig02_update.png)

*Hình 2 – UPDATE bảng works theo students*

## 3. DELETE theo bảng khác

```sql
DELETE FROM students USING works
    WHERE students.student_name = works.student_name AND works.id_work = 4;
```

![Hình 3 – DELETE bản ghi students theo works](images/fig03_delete.png)

*Hình 3 – DELETE bản ghi students theo works*

## 4–5. SELECT: chọn cột và lọc điều kiện

```sql
SELECT id_student, student_name FROM students;      -- một phần cột
SELECT * FROM works WHERE id_work < 4;               -- theo điều kiện
```

![Hình 4 – Chọn một phần cột](images/fig04_part_columns.png)

*Hình 4 – Chọn một phần cột*

![Hình 5 – Lọc theo điều kiện id_work](images/fig05_where.png)

*Hình 5 – Lọc theo điều kiện id_work*

## 6. Tích Descartes (Cartesian product)

```sql
SELECT * FROM works CROSS JOIN students;
```

![Hình 6 – Kết hợp hai bảng](images/fig06_join.png)

*Hình 6 – Kết hợp hai bảng*

> **Sửa so với bản gốc:** nhiệm vụ 6 yêu cầu **tích Descartes**, nhưng bản gốc dùng `INNER JOIN ... ON works.student_name = students.student_name` — đó là **phép nối có điều kiện**, chỉ ghép các dòng trùng `student_name`, **không phải** tích Descartes. Tích Descartes ghép **mọi** dòng của bảng này với **mọi** dòng của bảng kia (6 × 6 = 36 dòng), đúng cú pháp là `CROSS JOIN` (hoặc `FROM works, students` không kèm điều kiện). Ảnh trong báo cáo minh họa INNER JOIN; script đã dùng CROSS JOIN cho đúng yêu cầu.

## 7. Truy vấn con (subquery)

```sql
SELECT * FROM students WHERE student_name IN (SELECT student_name FROM works);
```

![Hình 7 – Lấy sinh viên có mặt trong bảng works](images/fig07_subquery.png)

*Hình 7 – Lấy sinh viên có mặt trong bảng works*

## 8. Hàm tổng hợp

```sql
ALTER TABLE students ADD student_point int;
UPDATE students SET student_point = 64 WHERE student_name = 'student_1';
...
SELECT sum(student_point), avg(student_point), min(student_point), max(student_point) FROM students;
-- sum=407, avg=81.4, min=64, max=100
```

![Hình 8 – sum, avg, min, max](images/fig08_aggregates.png)

*Hình 8 – sum, avg, min, max*

## 9–10. Sắp xếp

```sql
SELECT * FROM students ORDER BY student_point DESC;        -- giảm dần
SELECT * FROM students ORDER BY student_point LIMIT 3;     -- tăng dần, lấy 3 dòng
```

![Hình 9 – Sắp xếp giảm dần](images/fig09_order_desc.png)

*Hình 9 – Sắp xếp giảm dần*

## 11. GROUP BY

```sql
SELECT student_name, count(student_name) FROM works GROUP BY student_name;
```

![Hình 10 – Nhóm theo student_name](images/fig10_group_by.png)

*Hình 10 – Nhóm theo student_name*

## 12. Truy vấn lồng (CTE)

```sql
WITH good_students AS (
    SELECT student_name, count(student_name) AS cnt FROM works GROUP BY student_name
),
top_students AS (
    SELECT student_name FROM good_students WHERE cnt > 1
)
SELECT * FROM works WHERE student_name IN (SELECT student_name FROM top_students);
```

![Hình 11 – Truy vấn với CTE](images/fig11_cte.png)

*Hình 11 – Truy vấn với CTE*

> **Ghi chú nhỏ:** trong truy vấn con có hàm tổng hợp nên đặt **bí danh** cho cột `count(...)` (ở đây là `cnt`) rồi tham chiếu lại ở lớp ngoài, thay vì dùng từ khóa `count` làm tên cột — vừa rõ ràng vừa tránh nhầm với tên hàm.

## Kết luận

Đã thực hiện đầy đủ các thao tác DML trong PostgreSQL: INSERT, UPDATE (dựa trên bảng khác), DELETE (dựa trên bảng khác), và nhiều dạng SELECT — chọn cột, lọc điều kiện, tích Descartes, truy vấn con, hàm tổng hợp, sắp xếp, giới hạn, GROUP BY và CTE. Toàn bộ script đã được chạy kiểm chứng trên PostgreSQL 16.

Lỗi về khái niệm ở nhiệm vụ 6 (dùng INNER JOIN thay cho tích Descartes) đã được chỉ ra và sửa bằng `CROSS JOIN`. Qua bài nắm được cách quản lý và truy vấn dữ liệu, mối quan hệ giữa các bảng, và sự khác nhau giữa phép nối có điều kiện với tích Descartes.
