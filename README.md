# Database Information Security

Các bài lab môn **«Информационная безопасность баз данных»** (An ninh cơ sở dữ liệu) – ITMO, dùng **PostgreSQL**.

Mỗi lab có báo cáo tiếng Việt (thuật ngữ kỹ thuật giữ tiếng Anh) ở dạng Markdown và Word, kèm **mã nguồn SQL** và hình minh họa. Toàn bộ script SQL đã được **chạy kiểm chứng trên PostgreSQL 16**.

| Lab | Chủ đề | Nội dung chính |
|---|---|---|
| [Lab 1](Lab1_Basic_Structures) | Cấu trúc CSDL cơ bản | schema, table, type, enum, domain, sequence, index, constraint, view |
| [Lab 2](Lab2_Data_Manipulation) | Thao tác dữ liệu (DML) | INSERT/UPDATE/DELETE/SELECT, JOIN, aggregate, GROUP BY, CTE |
| [Lab 3](Lab3_Functions_Triggers) | Hàm và trigger | PL/pgSQL, trigger BEFORE/AFTER, SQL động, golden ratio |
| [Lab 4](Lab4_Access_Control_Audit) | Kiểm soát truy cập & audit | GRANT/REVOKE, sub-schema, view, Row-Level Security, trigger audit |
| [Lab 5](Lab5_Encryption) | Mã hóa (pgcrypto) | crypt/gen_salt/digest (SHA-1), pgp_sym_encrypt/decrypt |
| [Lab 6](Lab6_SQL_Injection) | SQL injection | dò cột/cấu trúc; **phòng chống** bằng prepared statement |

## Cấu trúc

Mỗi thư mục `LabN_*` gồm báo cáo `LabN_Report.md` / `.docx`, thư mục `images/`, và `sql/` (hoặc `src/`) chứa mã nguồn.

## Chạy thử

```bash
# ví dụ: nạp Lab 1 (chạy từ CSDL mặc định, script tự tạo CSDL n3247_22)
psql -U postgres -f Lab1_Basic_Structures/sql/lab1.sql
# Lab 6 - minh họa phòng chống injection (Python + psycopg2)
PGPASSWORD=... python3 Lab6_SQL_Injection/src/safe_login.py
```

## Ghi chú

Các báo cáo đã **sửa lỗi** trong bản gốc (ghi rõ trong các ô *“Sửa so với bản gốc”*), ví dụ:

- **Lab 1:** `CHECK (strpos('a', fullname) > 0)` đảo tham số (khiến mọi dòng bị từ chối) → `strpos(fullname, 'a')`; sửa tên bảng/schema gõ nhầm; thêm `MINVALUE` cho sequence giảm dần.
- **Lab 2:** nhiệm vụ "tích Descartes" bản gốc dùng `INNER JOIN` (sai khái niệm) → `CROSS JOIN`.
- **Lab 6:** mã Python ghi cứng mật khẩu CSDL → chuyển sang biến môi trường.

Mã SQL được tách ra thành file `.sql` thật và **chạy kiểm chứng trên PostgreSQL 16**; các giá trị kết quả trùng khớp ảnh chụp trong báo cáo gốc.

## Tác giả

Chu Van Doan — ITMO University, nhóm N3247.
