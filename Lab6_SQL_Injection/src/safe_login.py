#!/usr/bin/env python3
# Nhiệm vụ 3: dùng PREPARED STATEMENT (tham số hóa) để PHÒNG CHỐNG SQL injection.
# Thư viện psycopg2 tự escape tham số, nên chuỗi như "user1 or 1=1" được coi là
# DỮ LIỆU chứ không phải mã SQL -> đăng nhập giả mạo thất bại.
import os
import psycopg2

connection = psycopg2.connect(
    database=os.environ.get("PGDATABASE", "n3247_22_lab6"),
    user=os.environ.get("PGUSER", "postgres"),
    password=os.environ.get("PGPASSWORD", ""),   # đặt qua biến môi trường, KHÔNG ghi cứng mật khẩu
    host=os.environ.get("PGHOST", "localhost"),
    port=os.environ.get("PGPORT", "5432"),
)
cursor = connection.cursor()

username = input("Input username: ")
password = input("Input password: ")

# Truy vấn tham số hóa: %s là CHỖ GIỮ, không phải nối chuỗi
query = "SELECT * FROM info_user WHERE username = %s AND password = %s;"
cursor.execute(query, (username, password))   # tham số truyền riêng -> an toàn

result = cursor.fetchone()
print(result)                                  # None nếu không khớp (kể cả khi nhập "or 1=1")

cursor.close()
connection.close()
