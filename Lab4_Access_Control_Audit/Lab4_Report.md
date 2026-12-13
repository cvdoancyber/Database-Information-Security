# Lab 4 – Kiểm soát truy cập và hệ thống audit

## Mục tiêu và nhiệm vụ

Rèn kỹ năng **kiểm soát truy cập (access control)** và **audit** trong PostgreSQL.

Nhiệm vụ:

1. Chuẩn bị bảng dữ liệu;
2. Cấp quyền cho 3 người dùng (User1 toàn quyền, User2 insert/select/update, User3 delete);
3. Từ User3 cấp quyền delete cho User4 và kiểm tra;
4. Thu hồi toàn bộ quyền;
5. Tạo sub-schema riêng cho User1 và User2;
6. Tạo view ghép cột từ nhiều bảng và hạn chế truy cập;
7. Thiết lập **Row-Level Security (RLS)** theo người dùng hiện tại;
8. Tạo trigger ghi log INSERT/UPDATE/DELETE (audit).

## Môi trường thực hiện

| Thành phần | Giá trị |
|---|---|
| Hệ QTCSDL | PostgreSQL 16 |
| CSDL | `n3247_22_lab4` |
| Người dùng | user1, user2, user3, user4 |
| Mã nguồn | `sql/lab4.sql` |

> **Kiểm chứng:** toàn bộ `sql/lab4.sql` được **chạy lại trên PostgreSQL 16**; kết quả khớp báo cáo: RLS khiến user1 chỉ thấy các dòng `point >= 90`; view bị thu hồi quyền báo `permission denied`; trigger audit ghi đúng 5 dòng (3 INSERT, 1 UPDATE, 1 DELETE).

## 1. Chuẩn bị dữ liệu

```sql
CREATE TABLE foreign_students (id bigserial PRIMARY KEY, name varchar(30), age int, country varchar(30));
INSERT INTO foreign_students (name, age, country) VALUES
    ('Doan',22,'VietNam'),('DamThuong',20,'VietNam'),('Rikaono',22,'Japan'),('Aibeili',22,'China');
```

![Hình 1 – Tạo bảng foreign_students](images/fig01_table.png)

*Hình 1 – Tạo bảng foreign_students*

![Hình 2 – Nạp dữ liệu](images/fig02_insert.png)

*Hình 2 – Nạp dữ liệu*

## 2. Cấp quyền cho người dùng

```sql
CREATE USER user1 WITH PASSWORD 'pass1';   -- (tương tự user2, user3)
GRANT ALL ON foreign_students TO user1;                       -- toàn quyền (arwdDxt)
GRANT INSERT, SELECT, UPDATE ON foreign_students TO user2;    -- arw
GRANT DELETE ON foreign_students TO user3 WITH GRANT OPTION;  -- d* (được cấp lại)
```

Trong `\dp`, ký hiệu quyền: `a`=INSERT, `r`=SELECT, `w`=UPDATE, `d`=DELETE, `D`=TRUNCATE, `x`=REFERENCES, `t`=TRIGGER; dấu `*` nghĩa là có **GRANT OPTION**.

![Hình 3 – Cấp quyền cho user1, user2, user3](images/fig03_grants.png)

*Hình 3 – Cấp quyền cho user1, user2, user3*

## 3. User3 cấp quyền cho User4

```sql
SET ROLE user3;
GRANT DELETE ON foreign_students TO user4;   -- được phép nhờ WITH GRANT OPTION
RESET ROLE;
```

`\dp` hiển thị `user4=d/user3` — quyền delete do **user3** cấp (không phải postgres).

![Hình 4 – user3 cấp quyền delete cho user4](images/fig04_grant_user4.png)

*Hình 4 – user3 cấp quyền delete cho user4*

## 4. Thu hồi quyền

```sql
REVOKE ALL ON foreign_students FROM user1;
REVOKE INSERT, SELECT, UPDATE ON foreign_students FROM user2;
REVOKE DELETE ON foreign_students FROM user3 CASCADE;  -- CASCADE thu hồi cả quyền user4
```

> **Chú thích:** vì user3 đã cấp quyền cho user4, muốn thu hồi được quyền của user3 phải dùng **CASCADE**; khi đó quyền của user4 cũng bị thu hồi theo (không còn ai cấp). Sau khi thu hồi, chỉ còn chủ sở hữu `postgres=arwdDxt`.

![Hình 5 – Thu hồi toàn bộ quyền](images/fig05_revoke.png)

*Hình 5 – Thu hồi toàn bộ quyền*

## 5. Sub-schema riêng cho mỗi người dùng

```sql
CREATE SCHEMA subschema_u1 AUTHORIZATION user1;
CREATE SCHEMA subschema_u2 AUTHORIZATION user2;
CREATE TABLE subschema_u1.point1 (name text, point int);
CREATE TABLE subschema_u2.point2 (name text, point int);
```

![Hình 6 – Sub-schema cho user1 và user2](images/fig06_subschemas.png)

*Hình 6 – Sub-schema cho user1 và user2*

Mỗi người dùng chỉ thao tác được trên schema do mình sở hữu; user1 **không** truy cập được bảng trong `subschema_u2`.

## 6. View ghép nhiều bảng và hạn chế truy cập

```sql
CREATE VIEW student_info AS
    SELECT s.id, s.age, s.name, s2.point
    FROM foreign_students s, foreign_students2 s2
    WHERE s.id = s2.id;
REVOKE ALL ON student_info FROM user1;   -- hạn chế truy cập
```

![Hình 7 – Tạo view student_info](images/fig07_view.png)

*Hình 7 – Tạo view student_info*

Khi `SET ROLE user1` và truy vấn view → báo lỗi **permission denied**.

![Hình 8 – user1 bị từ chối truy cập view](images/fig08_view_denied.png)

*Hình 8 – user1 bị từ chối truy cập view*

## 7. Row-Level Security (RLS)

```sql
ALTER TABLE foreign_students2 ENABLE ROW LEVEL SECURITY;
CREATE POLICY lvl_pol ON foreign_students2 FOR SELECT TO user1 USING (point >= 90);
```

Chính sách giới hạn **theo dòng**: user1 chỉ thấy các dòng thỏa `point >= 90`. Kiểm chứng: toàn bảng có 4 dòng (88, 75, 90, 100), nhưng khi `SET ROLE user1` chỉ trả về 2 dòng (90, 100).

![Hình 9 – Chính sách RLS và kiểm thử](images/fig09_rls.png)

*Hình 9 – Chính sách RLS và kiểm thử*

## 8. Trigger audit ghi log

```sql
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
```

![Hình 10 – Hàm trigger logfunc()](images/fig10_logfunc.png)

*Hình 10 – Hàm trigger logfunc()*

Kiểm thử: 3 INSERT, 1 UPDATE, 1 DELETE trên `point_table` đều được ghi vào `log_table` kèm loại thao tác (`TG_OP`).

![Hình 11 – Trigger audit ghi log](images/fig11_audit_test.png)

*Hình 11 – Trigger audit ghi log*

## 9. Câu hỏi và trả lời (tóm tắt)

- **Mô hình kiểm soát truy cập:** DAC (tùy quyền – chủ sở hữu cấp quyền, như GRANT/REVOKE), MAC (bắt buộc – theo nhãn mật), RBAC (theo vai trò). PostgreSQL chủ yếu dùng DAC + RBAC (role).
- **Cú pháp phân quyền:** `GRANT <quyền> ON <đối tượng> TO <vai trò> [WITH GRANT OPTION]`, `REVOKE <quyền> ON <đối tượng> FROM <vai trò> [CASCADE]`.
- **Mô hình vai trò (role) và thuộc tính:** PostgreSQL hợp nhất user và group thành **role**; thuộc tính gồm LOGIN, SUPERUSER, CREATEDB, CREATEROLE, PASSWORD… Quyền có thể cấp cho role và kế thừa.
- **Phương thức xác thực và lưu trữ:** trust, password/md5/**scram-sha-256**, peer/ident, LDAP, certificate (cấu hình trong `pg_hba.conf`); mật khẩu nên lưu dạng băm (SCRAM), không lưu dạng rõ.
- **Cơ chế toàn vẹn:** PRIMARY KEY, FOREIGN KEY, UNIQUE, CHECK, NOT NULL, trigger, transaction.
- **Các mối đe dọa với DBMS:** SQL injection, truy cập trái phép/leo thang đặc quyền, rò rỉ dữ liệu, sửa/xóa trái phép, từ chối dịch vụ, nghe lén kết nối.
- **Bảo vệ theo chức năng DBMS:** xác thực, phân quyền (DAC/RBAC/RLS), mã hóa, audit/logging, sao lưu – khôi phục, kiểm soát toàn vẹn.
- **Chức năng của khóa chính:** định danh duy nhất mỗi bản ghi, không NULL, làm đích tham chiếu cho khóa ngoại, thường kèm index.

## Kết luận

Đã thực hiện đầy đủ kiểm soát truy cập trong PostgreSQL: cấp/thu hồi quyền (GRANT/REVOKE, WITH GRANT OPTION, CASCADE), cô lập người dùng bằng sub-schema, hạn chế view, bảo mật mức dòng (RLS) theo người dùng hiện tại, và audit bằng trigger ghi log mọi thao tác INSERT/UPDATE/DELETE. Toàn bộ đã được chạy kiểm chứng trên PostgreSQL 16. Qua bài nắm được các lớp kiểm soát truy cập (quyền đối tượng, schema, dòng) và cách ghi vết thao tác phục vụ audit an ninh CSDL.
