# Lab 3 – Hàm và trigger trong cơ sở dữ liệu

## Mục tiêu và nhiệm vụ

Rèn kỹ năng viết **thủ tục (procedure)**, **hàm (function)** và **trigger** trong PostgreSQL (PL/pgSQL).

Nhiệm vụ:

1. Viết thủ tục/hàm tính tổng hợp trên một bảng và cập nhật giá trị sang bảng khác;
2. Viết trigger tự động thực hiện nhiệm vụ 1 khi INSERT vào bảng nguồn;
3. Viết trigger chèn bản ghi vào bảng tương ứng dựa trên **ngày** của bản ghi;
4. Viết trigger thay thế giá trị khi chèn, theo một **từ điển** có sẵn;
5. Viết thủ tục in tổng của bản ghi đầu, cuối và bản ghi ở **vị trí tỉ lệ vàng (golden ratio)**.

## Môi trường thực hiện

| Thành phần | Giá trị |
|---|---|
| Hệ QTCSDL | PostgreSQL 16, ngôn ngữ **PL/pgSQL** |
| CSDL | `n3247_22`, dùng bảng `students` (có cột `student_point`) từ Lab 2 |
| Mã nguồn | `sql/lab3.sql` |

> **Kiểm chứng:** toàn bộ `sql/lab3.sql` được **chạy lại trên PostgreSQL 16**; mọi kết quả trùng khớp ảnh chụp: `avg_value()` = 81.4; sau khi thêm/sửa bản ghi `average` tự cập nhật 83.67 → 80.17; trigger từ điển đổi `школа` → `school`, `ручка` → `pen`; `total()` = 241.

## 1. Hàm tổng hợp cập nhật bảng khác

Bảng `average` lưu điểm trung bình; hàm `avg_value()` tính `avg(student_point)` và cập nhật `average`.

![Hình 1 – Bảng average](images/fig01_average_table.png)

*Hình 1 – Bảng average*

```sql
CREATE OR REPLACE FUNCTION avg_value() RETURNS real AS $$
DECLARE avg_p real;
BEGIN
    avg_p := (SELECT avg(student_point) FROM students);
    UPDATE average SET avg_point = avg_p;
    RETURN avg_p;
END $$ LANGUAGE plpgsql;
```

![Hình 2 – Hàm avg_value()](images/fig02_avg_func.png)

*Hình 2 – Hàm avg_value()*

![Hình 3 – Kết quả avg_value() = 81.4](images/fig03_avg_result.png)

*Hình 3 – Kết quả avg_value() = 81.4*

> **Ghi chú so với bản gốc:** nhiệm vụ gọi là "процедура" (procedure) nhưng được cài đặt bằng **FUNCTION** trả về `real`. Trong PostgreSQL, `CREATE PROCEDURE` không trả giá trị (chỉ dùng `CALL`), nên để vừa cập nhật vừa trả điểm trung bình thì FUNCTION là lựa chọn phù hợp.

## 2. Trigger tự động cập nhật điểm trung bình

```sql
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
```

![Hình 4 – Định nghĩa trigger](images/fig04_trigger_def.png)

*Hình 4 – Định nghĩa trigger*

Kiểm tra: thêm `student_2` (95 điểm) → `average` = 83.67; sửa điểm `student_2` thành 74 → `average` = 80.17.

![Hình 5 – Trigger tự cập nhật average](images/fig05_trigger_test.png)

*Hình 5 – Trigger tự cập nhật average*

## 3. Trigger chèn theo ngày (phân mảnh theo date)

Bảng `room` lưu thông tin phòng kèm cột `time DATE`. Trigger `check_time_room()` tạo bảng con `date_<YYYY_MM_DD>` (nếu chưa có) và chèn bản ghi vào đó — tức **phân mảnh dữ liệu theo ngày** bằng SQL động.

![Hình 6 – Bảng room](images/fig06_room_table.png)

*Hình 6 – Bảng room*

```sql
CREATE OR REPLACE FUNCTION check_time_room() RETURNS TRIGGER AS $$
BEGIN
    EXECUTE 'CREATE TABLE IF NOT EXISTS date_' || TO_CHAR(NEW.time, 'YYYY_MM_DD') ||
            ' (id INT PRIMARY KEY, length INT, width INT, height INT)';
    EXECUTE 'INSERT INTO date_' || TO_CHAR(NEW.time, 'YYYY_MM_DD') ||
            ' (id, length, width, height) VALUES ($1, $2, $3, $4)'
            USING NEW.id, NEW.length, NEW.width, NEW.height;
    RETURN NEW;
END $$ LANGUAGE plpgsql;
```

![Hình 7 – Hàm check_time_room()](images/fig07_check_room_func.png)

*Hình 7 – Hàm check_time_room()*

Kiểm chứng: chèn phòng với `time = 2024-11-20` và `2024-11-21` sinh ra hai bảng `date_2024_11_20`, `date_2024_11_21` chứa đúng bản ghi.

## 4. Trigger thay thế theo từ điển

Bảng `dictionary` (english ↔ russian). Trigger `translate_word()` **BEFORE INSERT** trên `russian_to_english`: nếu từ chèn vào là tiếng Nga có trong từ điển thì đổi thành từ tiếng Anh tương ứng.

![Hình 8 – Bảng dictionary](images/fig08_dictionary.png)

*Hình 8 – Bảng dictionary*

```sql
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
```

![Hình 9 – Hàm translate_word()](images/fig09_translate_func.png)

*Hình 9 – Hàm translate_word()*

Kiểm chứng: chèn `школа` → lưu thành `school`; chèn `ручка` → lưu thành `pen`.

![Hình 10 – Trigger từ điển hoạt động](images/fig10_translate_test.png)

*Hình 10 – Trigger từ điển hoạt động*

## 5. Thủ tục tổng theo tỉ lệ vàng

Bảng `student_point` gồm 7 bản ghi điểm. Thủ tục `total()` tính tổng của bản ghi **đầu** (`id = 1`), **cuối** (`id = count`) và bản ghi ở **vị trí tỉ lệ vàng** (`round(count × 0.618)`).

![Hình 11 – Bảng student_point](images/fig11_student_point.png)

*Hình 11 – Bảng student_point*

```sql
CREATE OR REPLACE FUNCTION total() RETURNS INT AS $$
DECLARE sum_ INT; count_ INT; gold_index INT;
BEGIN
    SELECT COUNT(*) INTO count_ FROM student_point;
    gold_index := ROUND(count_ * 0.618);
    SELECT SUM(point) INTO sum_ FROM student_point
        WHERE id = 1 OR id = count_ OR id = gold_index;
    RETURN sum_;
END $$ LANGUAGE plpgsql;
```

![Hình 12 – Hàm total() = 241](images/fig12_total_func.png)

*Hình 12 – Hàm total() = 241*

Với 7 bản ghi: `gold_index = round(7 × 0.618) = 4`, nên tổng = điểm[1] + điểm[7] + điểm[4] = 78 + 67 + 96 = **241** (khớp kết quả chạy).

## 6. Câu hỏi và trả lời

**1. Trigger là gì? Cú pháp cơ bản? Khi nào dùng?** Trigger là hàm được gọi **tự động** khi xảy ra sự kiện (INSERT/UPDATE/DELETE) trên bảng. Cú pháp: `CREATE TRIGGER <tên> {BEFORE|AFTER} {sự kiện} ON <bảng> FOR EACH {ROW|STATEMENT} EXECUTE PROCEDURE <hàm>()`. Dùng để: cập nhật trường/bảng cache, kiểm soát giá trị phụ thuộc, thực thi quy tắc nghiệp vụ, kiểm soát ràng buộc phức tạp, kiểm tra định dạng/giá trị, tự sửa lỗi dữ liệu.

**2. Transaction và tính chất ACID.** Transaction là chuỗi thao tác không thể chia nhỏ với CSDL. **Atomicity** (nguyên tử): thực hiện trọn vẹn hoặc không gì cả. **Consistency** (nhất quán): đưa CSDL từ trạng thái hợp lệ này sang trạng thái hợp lệ khác. **Isolation** (cô lập): các transaction không ảnh hưởng lẫn nhau. **Durability** (bền vững): thay đổi đã commit được lưu vĩnh viễn.

**3. Các dị thường khi chạy transaction.** *Lost update* (mất cập nhật), *Dirty read* (đọc dữ liệu chưa commit rồi bị rollback), *Non-repeatable read* (đọc lại cùng dòng ra giá trị khác), *Phantom read* (đọc lại cùng điều kiện ra tập dòng khác).

**4. Các mức cô lập.** Read Uncommitted (thấp nhất), Read Committed (mặc định của PostgreSQL), Repeatable Read, Snapshot, Serializable (cao nhất). Mức càng cao càng ít dị thường nhưng càng giảm tính song song.

**5. Nhật ký transaction (transaction log / WAL).** Ghi lại mọi thay đổi trước khi áp dụng (Write-Ahead Logging), gồm các bản ghi về thao tác, checkpoint, commit/rollback; dùng để khôi phục sau sự cố.

**6. Chiến lược ghi nhật ký.** Đồng bộ (synchronous – chờ ghi WAL xong mới báo thành công), bất đồng bộ (asynchronous), lưu trữ WAL (archiving), sao lưu (backup).

**7. Audit sự kiện CSDL.** Các sự kiện quan trọng về an ninh: đăng nhập thất bại, cố gắng vượt cơ chế bảo mật/đổi quyền, thay đổi/đọc dữ liệu trái phép, lỗi/sự cố của DBMS, các truy vấn/thủ tục bất thường.

## Kết luận

Đã viết các hàm và trigger trong PL/pgSQL: hàm tổng hợp cập nhật bảng khác, trigger tự cập nhật điểm trung bình, trigger phân mảnh bản ghi theo ngày bằng SQL động, trigger thay thế giá trị theo từ điển, và thủ tục tính tổng theo tỉ lệ vàng. Toàn bộ đã được chạy kiểm chứng trên PostgreSQL 16 với kết quả trùng khớp báo cáo gốc. Qua bài nắm được cách dùng trigger để tự động hóa logic nghiệp vụ và toàn vẹn dữ liệu, cùng lý thuyết về transaction, ACID, các dị thường và mức cô lập.
