# Lab 5 – Mã hóa trong PostgreSQL (pgcrypto)

## Mục tiêu và nhiệm vụ

Rèn kỹ năng **mã hóa** trong PostgreSQL bằng extension **pgcrypto**.

Nhiệm vụ:

1. Tạo bảng có hai cột chứa giá trị **băm (hash)**, trong đó một cột sinh bằng thuật toán **SHA-1**; kiểm tra mật khẩu nhập vào;
2. Tạo bảng có cột kiểu **byte (bytea)**, **mã hóa** cột đó và cho thấy người dùng giải mã lại bằng khóa đã dùng.

## Môi trường thực hiện

| Thành phần | Giá trị |
|---|---|
| Hệ QTCSDL | PostgreSQL 16 |
| Extension | **pgcrypto** (crypt, gen_salt, digest, pgp_sym_encrypt/decrypt) |
| CSDL | `n3247_22_lab5` |
| Mã nguồn | `sql/lab5.sql` |

> **Kiểm chứng:** `sql/lab5.sql` được **chạy lại trên PostgreSQL 16**: kiểm tra mật khẩu đúng cho `t|t`, sai cho `f|f`; giải mã đúng khóa trả `Welcome to back`, sai khóa báo `ERROR: Wrong key or corrupt data`.

## 1. Cài đặt pgcrypto

```sql
CREATE EXTENSION pgcrypto;
\dx   -- kiểm tra extension đã cài
```

![Hình 1 – Cài đặt extension pgcrypto](images/fig01_pgcrypto.png)

*Hình 1 – Cài đặt extension pgcrypto*

## 2. Nhiệm vụ 1 – Băm và kiểm tra mật khẩu

```sql
CREATE TABLE hash_password(id bigserial, value_hash1 text, value_hash2 text);
INSERT INTO hash_password (value_hash1, value_hash2)
    VALUES (crypt('password1', gen_salt('md5')), digest('password2', 'sha1'));
```

- `crypt('password1', gen_salt('md5'))` – băm **có muối (salt)** bằng `crypt()`; muối ngẫu nhiên nên hai lần băm cùng mật khẩu cho kết quả khác nhau;
- `digest('password2', 'sha1')` – băm **SHA-1** (dạng bytea).

![Hình 2 – Tạo bảng và chèn giá trị băm](images/fig02_hash_table.png)

*Hình 2 – Tạo bảng và chèn giá trị băm*

Kiểm tra mật khẩu: so sánh lại bằng chính hàm băm.

```sql
-- sai mật khẩu -> f | f
SELECT (value_hash1 = crypt('mypassword', value_hash1)) AS match1,
       (value_hash2::bytea = digest('mypassword2', 'sha1')) AS match2 FROM hash_password;
-- đúng mật khẩu -> t | t
SELECT (value_hash1 = crypt('password1', value_hash1)) AS match1,
       (value_hash2::bytea = digest('password2', 'sha1')) AS match2 FROM hash_password;
```

![Hình 3 – Kiểm tra mật khẩu nhập vào](images/fig03_verify.png)

*Hình 3 – Kiểm tra mật khẩu nhập vào*

Với `crypt()`, muối đã nằm sẵn trong chuỗi băm nên khi kiểm tra chỉ cần truyền lại chính chuỗi băm làm tham số muối: `crypt('<nhập>', value_hash1) = value_hash1`.

> **Lưu ý an toàn (để đánh giá đúng):** bài yêu cầu dùng **SHA-1**, nhưng cần biết SHA-1 (và MD5) đã **không còn an toàn** để lưu mật khẩu: SHA-1 ở đây **không có muối** nên dễ bị tấn công bằng bảng cầu vồng (rainbow table), còn `gen_salt('md5')` dùng MD5-crypt cũng yếu. Trong thực tế nên dùng `crypt(..., gen_salt('bf'))` (bcrypt) hoặc thuật toán mạnh hơn (scrypt/Argon2) có muối và nhiều vòng lặp.

## 3. Nhiệm vụ 2 – Mã hóa/giải mã dữ liệu bytea

```sql
CREATE TABLE lab5_2 (id bigserial, data bytea);
INSERT INTO lab5_2 (data) VALUES (pgp_sym_encrypt('Welcome to back', 'key1'));
SELECT id, left(data::text, 30) FROM lab5_2;   -- dữ liệu đã mã hóa, không đọc được
```

![Hình 4 – Mã hóa dữ liệu bằng pgp_sym_encrypt](images/fig04_encrypt.png)

*Hình 4 – Mã hóa dữ liệu bằng pgp_sym_encrypt*

Giải mã bằng **đúng khóa** thì lấy lại nội dung; **sai khóa** thì báo lỗi.

```sql
SELECT id, pgp_sym_decrypt(data::bytea, 'key1') AS data FROM lab5_2;  -- 'Welcome to back'
SELECT id, pgp_sym_decrypt(data::bytea, 'key2') FROM lab5_2;          -- ERROR: Wrong key or corrupt data
```

![Hình 5 – Giải mã đúng khóa / sai khóa](images/fig05_decrypt.png)

*Hình 5 – Giải mã đúng khóa / sai khóa*

`pgp_sym_encrypt`/`pgp_sym_decrypt` là **mã hóa đối xứng** (dùng chung một khóa) theo chuẩn OpenPGP; kết quả có kèm thông tin kiểm tra toàn vẹn nên sai khóa sẽ bị phát hiện ngay.

## 4. Lý thuyết: mã hóa trong CSDL (tóm tắt)

**Yêu cầu của bảo vệ bằng mật mã trong DBMS:** hiệu năng mã hóa đủ nhanh; minh bạch với ứng dụng; **quản lý khóa** tốt; tách biệt nghiêm ngặt khóa và dữ liệu đã mã hóa; dùng bộ dữ liệu/khóa khác nhau cho các đối tượng khác nhau.

**Các mức mã hóa:**

- **Mức thiết bị lưu trữ (storage-level):** mã hóa ở hệ thống lưu trữ (bảo vệ dữ liệu "at rest"). Ưu: không phải sửa ứng dụng. Nhược: hệ lưu trữ không biết cấu trúc CSDL nên chiến lược mã hóa thô (cả volume), không mã hóa chọn lọc theo cột/hàng.
- **Mức DBMS (database-level):** mã hóa khi dữ liệu được chèn/đọc, có thể chi tiết tới **bảng, cột, hàng** và theo điều kiện/quyền người dùng. Nhược: có thể phải sửa ứng dụng và **giảm hiệu năng** (thường không dùng được index trên dữ liệu đã mã hóa). Đây là mức mà pgcrypto hoạt động.
- **Mức ứng dụng (application-level):** ứng dụng tự mã hóa trước khi lưu — kiểm soát khóa tốt nhất nhưng CSDL không thao tác được trên dữ liệu đã mã hóa.

**Quản lý khóa** là khâu then chốt: khóa phải được lưu tách khỏi dữ liệu mã hóa; nếu lưu khóa cạnh dữ liệu (như truyền thẳng vào `pgp_sym_encrypt`) thì ai truy cập được truy vấn/log cũng có thể lộ khóa.

## Kết luận

Đã dùng extension **pgcrypto** để: (1) lưu mật khẩu dưới dạng băm có muối (`crypt`) và băm SHA-1 (`digest`), kiểm tra mật khẩu nhập vào bằng cách băm lại và so sánh; (2) mã hóa/giải mã đối xứng dữ liệu bytea bằng `pgp_sym_encrypt`/`pgp_sym_decrypt`, cho thấy chỉ đúng khóa mới giải mã được. Toàn bộ đã chạy kiểm chứng trên PostgreSQL 16.

Qua bài nắm được các hàm mật mã trong PostgreSQL và các mức mã hóa (thiết bị lưu trữ, DBMS, ứng dụng), cùng tầm quan trọng của việc chọn thuật toán băm mạnh có muối (thay vì SHA-1/MD5) và quản lý khóa an toàn.
