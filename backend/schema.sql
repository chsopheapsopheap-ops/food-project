-- Khmer Eats — MySQL schema.
-- (KH) គ្រោងតារាង MySQL សម្រាប់កម្មវិធី Khmer Eats។
--
-- Run with:
--   C:\xampp\mysql\bin\mysql.exe -u root < schema.sql

CREATE DATABASE IF NOT EXISTS khmer_eats
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE khmer_eats;

-- One row per staff account.
CREATE TABLE IF NOT EXISTS users (
  id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(120) NOT NULL,
  email VARCHAR(190) NOT NULL UNIQUE,
  password VARCHAR(255) NOT NULL,
  role VARCHAR(40) NOT NULL DEFAULT 'Cashier',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE = InnoDB;

-- One row per completed sale.
-- user_email keeps each account's history and reports separate.
CREATE TABLE IF NOT EXISTS orders (
  id INT AUTO_INCREMENT PRIMARY KEY,
  invoice VARCHAR(40) NOT NULL UNIQUE,
  user_email VARCHAR(190) NOT NULL,
  subtotal DECIMAL(10, 2) NOT NULL DEFAULT 0,
  tax DECIMAL(10, 2) NOT NULL DEFAULT 0,
  total DECIMAL(10, 2) NOT NULL DEFAULT 0,
  payment_method VARCHAR(40) NOT NULL DEFAULT 'Cash',
  cashier VARCHAR(120) NOT NULL DEFAULT 'Cashier',
  customer_name VARCHAR(120) NOT NULL DEFAULT '',
  customer_phone VARCHAR(40) NOT NULL DEFAULT '',
  created_at DATETIME NOT NULL,
  INDEX idx_orders_user_email (user_email),
  INDEX idx_orders_created_at (created_at)
) ENGINE = InnoDB;

-- Line items of each order (product name and price are snapshots).
CREATE TABLE IF NOT EXISTS order_items (
  id INT AUTO_INCREMENT PRIMARY KEY,
  order_id INT NOT NULL,
  product_id INT NOT NULL,
  product_name VARCHAR(120) NOT NULL,
  price DECIMAL(10, 2) NOT NULL DEFAULT 0,
  quantity INT NOT NULL DEFAULT 1,
  CONSTRAINT fk_order_items_order
    FOREIGN KEY (order_id) REFERENCES orders (id)
    ON DELETE CASCADE
) ENGINE = InnoDB;
