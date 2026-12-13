# Lab 6 – SQL injection: nhận biết và phòng chống

## Mục tiêu và nhiệm vụ

Hiểu về lỗ hổng **SQL injection** và cách **phòng chống**.

Nhiệm vụ:

1. Khi dùng phép UNION, cho thấy kẻ tấn công có thể biết **số cột** của bảng thứ hai;
2. Đề xuất cách lấy **cấu trúc CSDL** (tên cột, kiểu dữ liệu);
3. Minh họa cách dùng **câu lệnh tham số hóa (prepared statement)** để phòng chống, trên một ngôn ngữ lập trình (Python).

> **Bối cảnh:** đây là bài thực hành an ninh CSDL nhằm **hiểu lỗ hổng để phòng chống**. Các kỹ thuật dò cột/cấu trúc chỉ minh họa trên CSDL thử nghiệm của chính người làm; trọng tâm của bài là biện pháp **phòng chống** ở nhiệm vụ 3. Không được dùng các kỹ thuật này với hệ thống không được phép.

## Môi trường thực hiện

| Thành phần | Giá trị |
|---|---|
| Hệ QTCSDL | PostgreSQL 16 |
| CSDL | `n3247_22_lab6` |
| Ngôn ngữ (phòng chống) | Python 3 + `psycopg2` |
| Mã nguồn | `sql/lab6.sql`, `src/safe_login.py` |

> **Kiểm chứng:** đã **chạy lại trên PostgreSQL 16**. Đặc biệt `src/safe_login.py` được chạy thật: khi nhập chuỗi tấn công `user1 or 1=1`, kết quả là **None** (đăng nhập thất bại) — chứng minh prepared statement vô hiệu hóa injection; khi nhập đúng `user1 / passworduser1` thì trả về đúng bản ghi.

## 1. Nhiệm vụ 1 – Dò số cột của bảng

Phép **UNION** yêu cầu hai truy vấn có **cùng số cột**. Kẻ tấn công lợi dụng điều này (hoặc dùng `information_schema`) để biết số cột.

```sql
CREATE TABLE students (id BIGSERIAL PRIMARY KEY, name VARCHAR(30), age INT, country VARCHAR(50));
INSERT INTO students (name, age, country) VALUES ('huan',23,'VietNam'), ...;
```

![Hình 1 – Bảng students](images/fig01_students.png)

*Hình 1 – Bảng students*

```sql
SELECT value FROM count_column
UNION
SELECT count(column_name) FROM information_schema.columns WHERE table_name = 'students';  -- 4
```

![Hình 2 – Biết số cột của bảng (= 4)](images/fig02_count_columns.png)

*Hình 2 – Biết số cột của bảng (= 4)*

Trong tấn công thực tế, kẻ tấn công thường dò số cột bằng `ORDER BY 1,2,3,...` (tăng dần tới khi lỗi) hoặc `UNION SELECT NULL, NULL, ...` (thêm NULL tới khi khớp), từ đó biết cần bao nhiêu cột để ghép truy vấn độc hại.

## 2. Nhiệm vụ 2 – Lấy cấu trúc CSDL

`information_schema.columns` cho biết **tên cột** và **kiểu dữ liệu** của mọi bảng — thông tin kẻ tấn công cần để khai thác tiếp.

```sql
SELECT column_name, data_type FROM information_schema.columns WHERE table_name = 'students';
-- id (bigint), age (integer), name (character varying), country (character varying)
```

![Hình 3 – Lấy cấu trúc bảng](images/fig03_structure.png)

*Hình 3 – Lấy cấu trúc bảng*

## 3. Nhiệm vụ 3 – Phòng chống bằng câu lệnh tham số hóa

Bảng đăng nhập mẫu:

```sql
CREATE TABLE info_user (id BIGSERIAL, username VARCHAR(20), password VARCHAR(20));
INSERT INTO info_user (username, password) VALUES ('user1','passworduser1'), ('user2','passworduser2');
```

![Hình 4 – Bảng info_user](images/fig04_info_user.png)

*Hình 4 – Bảng info_user*

**Nguyên nhân lỗ hổng:** nếu truy vấn được **nối chuỗi** trực tiếp, ví dụ
`"SELECT * FROM info_user WHERE username='" + u + "' AND password='" + p + "'"`,
thì nhập `u = ' OR '1'='1` sẽ biến điều kiện luôn đúng và đăng nhập trái phép.

**Cách phòng chống — prepared statement (tham số hóa):** dùng `%s` làm **chỗ giữ** và truyền tham số riêng; thư viện tự escape nên dữ liệu nhập vào **không bao giờ** bị hiểu là mã SQL.

```python
query = "SELECT * FROM info_user WHERE username = %s AND password = %s;"
cursor.execute(query, (username, password))   # tham số truyền riêng -> an toàn
result = cursor.fetchone()
print(result)
```

![Hình 5 – Mã Python dùng tham số hóa](images/fig05_python_code.png)

*Hình 5 – Mã Python dùng tham số hóa*

**Kiểm chứng (chạy thật):** nhập chuỗi tấn công `user1 or 1=1` ở cả username/password → kết quả **None** (đăng nhập thất bại); nhập đúng `user1 / passworduser1` → trả về bản ghi `(1, 'user1', 'passworduser1')`.

![Hình 6 – Tấn công "or 1=1" bị vô hiệu (None)](images/fig06_injection_blocked.png)

*Hình 6 – Tấn công "or 1=1" bị vô hiệu (None)*

![Hình 7 – Đăng nhập đúng trả về bản ghi](images/fig07_login_results.png)

*Hình 7 – Đăng nhập đúng trả về bản ghi*

> **Sửa/cải tiến so với bản gốc:** mã gốc ghi **cứng** mật khẩu kết nối CSDL trong file nguồn (`password="..."`). Điều này chính là một rủi ro bảo mật (lộ thông tin khi chia sẻ mã). Bản này lấy mật khẩu qua **biến môi trường** (`os.environ`), không ghi cứng. Logic tham số hóa chống injection được giữ nguyên.

## 4. Các biện pháp phòng chống khác

Ngoài prepared statement, nên kết hợp:

- **Kiểm tra/chuẩn hóa đầu vào** (validate, whitelist) nhưng không coi đây là biện pháp chính;
- **Nguyên tắc tối thiểu quyền** (least privilege): tài khoản ứng dụng chỉ có quyền cần thiết, không dùng superuser;
- **Stored procedure/ORM** dùng tham số hóa;
- **Giới hạn thông báo lỗi** để không lộ cấu trúc CSDL;
- **WAF** và giám sát/audit truy vấn bất thường (liên hệ Lab 4).

## Kết luận

Đã minh họa cách kẻ tấn công có thể dò **số cột** và **cấu trúc CSDL** (qua UNION và `information_schema`), và quan trọng nhất là cách **phòng chống SQL injection** bằng **câu lệnh tham số hóa**. Phần phòng chống được **chạy kiểm chứng thực tế**: chuỗi tấn công `or 1=1` bị vô hiệu (trả về None), trong khi thông tin đăng nhập hợp lệ vẫn hoạt động đúng.

Bài cho thấy nguyên nhân gốc của SQL injection là **trộn lẫn mã và dữ liệu** khi nối chuỗi truy vấn; biện pháp căn bản là **tách dữ liệu khỏi mã** bằng prepared statement, kết hợp tối thiểu quyền và giám sát.
