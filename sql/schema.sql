SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;

CREATE DATABASE IF NOT EXISTS mbclibrary_v2
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_general_ci;
USE mbclibrary_v2;

-- Reference tables
CREATE TABLE roles (
  role_id TINYINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  role_name VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE users (
  user_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  id_no VARCHAR(50) NOT NULL UNIQUE,
  firstname VARCHAR(150) NOT NULL,
  lastname VARCHAR(150) NOT NULL,
  email VARCHAR(150) NOT NULL UNIQUE,
  phone VARCHAR(30),
  password_hash VARCHAR(255) NOT NULL,
  status TINYINT(1) NOT NULL DEFAULT 1,
  acc_creation TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  role_id TINYINT UNSIGNED NOT NULL,
  CONSTRAINT fk_users_role FOREIGN KEY (role_id) REFERENCES roles(role_id)
);

CREATE TABLE authors (
  author_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(255) NOT NULL,
  UNIQUE KEY uq_author_name (name)
);

CREATE TABLE publishers (
  publisher_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(255) NOT NULL UNIQUE
);

CREATE TABLE categories (
  category_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE books (
  book_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  isbn VARCHAR(20) NOT NULL,
  title VARCHAR(255) NOT NULL,
  publisher_id INT UNSIGNED,
  date_published DATE,
  book_cover VARCHAR(255),
  CONSTRAINT uq_books_isbn_title UNIQUE (isbn, title),
  CONSTRAINT fk_books_publisher FOREIGN KEY (publisher_id) REFERENCES publishers(publisher_id)
);

CREATE TABLE book_authors (
  book_id INT UNSIGNED NOT NULL,
  author_id INT UNSIGNED NOT NULL,
  PRIMARY KEY (book_id, author_id),
  CONSTRAINT fk_ba_book FOREIGN KEY (book_id) REFERENCES books(book_id) ON DELETE CASCADE,
  CONSTRAINT fk_ba_author FOREIGN KEY (author_id) REFERENCES authors(author_id) ON DELETE CASCADE
);

CREATE TABLE book_categories (
  book_id INT UNSIGNED NOT NULL,
  category_id INT UNSIGNED NOT NULL,
  PRIMARY KEY (book_id, category_id),
  CONSTRAINT fk_bc_book FOREIGN KEY (book_id) REFERENCES books(book_id) ON DELETE CASCADE,
  CONSTRAINT fk_bc_category FOREIGN KEY (category_id) REFERENCES categories(category_id) ON DELETE CASCADE
);

-- Physical copies of a book
CREATE TABLE book_copies (
  copy_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  book_id INT UNSIGNED NOT NULL,
  barcode VARCHAR(64) NOT NULL UNIQUE, -- can be QR or printed barcode
  qr_code VARCHAR(255),
  is_available TINYINT(1) NOT NULL DEFAULT 1, -- derived but kept for quick checks; enforced via constraints/transactions
  CONSTRAINT fk_copy_book FOREIGN KEY (book_id) REFERENCES books(book_id) ON DELETE CASCADE
);

-- Loan transactions
CREATE TABLE loans (
  loan_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id INT UNSIGNED NOT NULL,
  copy_id INT UNSIGNED NOT NULL,
  date_borrowed DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  date_return_expected DATE NOT NULL,
  date_returned DATETIME DEFAULT NULL,
  status ENUM('borrowed','returned') NOT NULL DEFAULT 'borrowed',
  overdue_days INT UNSIGNED DEFAULT 0,
  CONSTRAINT fk_loans_user FOREIGN KEY (user_id) REFERENCES users(user_id),
  CONSTRAINT fk_loans_copy FOREIGN KEY (copy_id) REFERENCES book_copies(copy_id),
  CONSTRAINT uq_active_loan UNIQUE (copy_id, status) -- prevents multiple active loans on the same copy
);

-- Reservations
CREATE TABLE reservations (
  reservation_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id INT UNSIGNED NOT NULL,
  book_id INT UNSIGNED NOT NULL,
  reservation_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  status ENUM('active','fulfilled','cancelled') NOT NULL DEFAULT 'active',
  CONSTRAINT fk_res_user FOREIGN KEY (user_id) REFERENCES users(user_id),
  CONSTRAINT fk_res_book FOREIGN KEY (book_id) REFERENCES books(book_id)
);

-- Fines and payments
CREATE TABLE fines (
  fine_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  loan_id INT UNSIGNED NOT NULL,
  amount DECIMAL(10,2) NOT NULL CHECK (amount >= 0),
  assessed_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  paid_at DATETIME DEFAULT NULL,
  status ENUM('pending','paid','waived') NOT NULL DEFAULT 'pending',
  CONSTRAINT fk_fines_loan FOREIGN KEY (loan_id) REFERENCES loans(loan_id)
);

-- Audit log
CREATE TABLE audit_log (
  audit_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id INT UNSIGNED,
  action VARCHAR(50) NOT NULL,
  entity VARCHAR(50) NOT NULL,
  entity_id VARCHAR(100) NOT NULL,
  details JSON,
  event_time TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_audit_entity_time (entity, event_time),
  CONSTRAINT fk_audit_user FOREIGN KEY (user_id) REFERENCES users(user_id)
);

-- Helpful indexes
CREATE INDEX idx_books_isbn ON books(isbn);
CREATE INDEX idx_loans_user_status ON loans(user_id, status);
CREATE INDEX idx_loans_copy_status ON loans(copy_id, status);
CREATE INDEX idx_reservations_book_status ON reservations(book_id, status);
CREATE INDEX idx_fines_status ON fines(status);

COMMIT;