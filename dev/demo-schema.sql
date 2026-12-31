-- Independently authored minimal synthetic demo schema.
-- Only homepage/login/dashboard smoke testing is supported.
-- Never use for a real school or as a migration of the historical dump.
CREATE TABLE demo_schema_marker (
  version VARCHAR(64) PRIMARY KEY
);
INSERT INTO demo_schema_marker (version) VALUES ('schoolerp-independent-demo-v1');
CREATE TABLE admin (
  admin_id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  admin_email VARCHAR(254) NOT NULL UNIQUE,
  admin_password VARCHAR(255) NOT NULL,
  admin_name VARCHAR(128) NOT NULL
);
CREATE TABLE student (
  student_id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY
);
