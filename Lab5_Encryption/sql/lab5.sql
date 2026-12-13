-- Lab 5 – Mã hóa trong PostgreSQL (extension pgcrypto)
-- Chạy trên CSDL n3247_22_lab5

-- Cài extension pgcrypto (cung cấp crypt, gen_salt, digest, pgp_sym_encrypt...)
CREATE EXTENSION IF NOT EXISTS pgcrypto;
\dx

-- ===== Nhiệm vụ 1: bảng với hai cột băm (một cột SHA-1) =====
CREATE TABLE hash_password(id bigserial, value_hash1 text, value_hash2 text);

-- value_hash1: băm có muối bằng crypt()/MD5-crypt; value_hash2: băm SHA-1 bằng digest()
INSERT INTO hash_password (value_hash1, value_hash2)
    VALUES (crypt('password1', gen_salt('md5')), digest('password2', 'sha1'));
SELECT * FROM hash_password;

-- Kiểm tra mật khẩu nhập vào:
--  crypt('<nhập>', value_hash1) = value_hash1  -> true nếu đúng
--  digest('<nhập>', 'sha1') = value_hash2      -> true nếu đúng
SELECT (value_hash1 = crypt('mypassword', value_hash1)) AS match1,
       (value_hash2::bytea = digest('mypassword2', 'sha1')) AS match2
FROM hash_password;                      -- f | f (sai)

SELECT (value_hash1 = crypt('password1', value_hash1)) AS match1,
       (value_hash2::bytea = digest('password2', 'sha1')) AS match2
FROM hash_password;                      -- t | t (đúng)

-- ===== Nhiệm vụ 2: cột kiểu byte, mã hóa và giải mã =====
CREATE TABLE lab5_2 (id bigserial, data bytea);

-- Mã hóa đối xứng bằng pgp_sym_encrypt với khóa 'key1'
INSERT INTO lab5_2 (data) VALUES (pgp_sym_encrypt('Welcome to back', 'key1'));
SELECT id, left(data::text, 30) FROM lab5_2;     -- dữ liệu đã mã hóa (không đọc được)

-- Giải mã đúng khóa
SELECT id, pgp_sym_decrypt(data::bytea, 'key1') AS data FROM lab5_2;  -- 'Welcome to back'

-- Giải mã sai khóa -> lỗi
-- SELECT id, pgp_sym_decrypt(data::bytea, 'key2') FROM lab5_2;  -- ERROR: Wrong key or corrupt data
