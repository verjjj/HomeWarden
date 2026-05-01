CREATE DATABASE IF NOT EXISTS homewarden_db
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE homewarden_db;

CREATE TABLE IF NOT EXISTS users (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(120) NULL,
  email VARCHAR(255) NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS finance_categories (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id INT UNSIGNED NOT NULL,
  title VARCHAR(120) NOT NULL,
  is_income TINYINT(1) NOT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uniq_user_category_type (user_id, title, is_income),
  CONSTRAINT fk_finance_categories_user
    FOREIGN KEY (user_id) REFERENCES users(id)
    ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS resources (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id INT UNSIGNED NOT NULL,
  client_id VARCHAR(80) NULL,
  name VARCHAR(160) NOT NULL,
  category VARCHAR(120) NOT NULL,
  unit VARCHAR(32) NOT NULL,
  quantity DECIMAL(14,3) NOT NULL DEFAULT 0,
  critical_level DECIMAL(14,3) NOT NULL DEFAULT 0,
  expiry_date DATE NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  KEY idx_resources_user (user_id),
  KEY idx_resources_expiry (expiry_date),
  UNIQUE KEY uniq_resources_user_client (user_id, client_id),
  CONSTRAINT fk_resources_user
    FOREIGN KEY (user_id) REFERENCES users(id)
    ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS resource_operations (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  resource_id BIGINT UNSIGNED NOT NULL,
  operation_type ENUM('replenish', 'consume') NOT NULL,
  amount DECIMAL(14,3) NOT NULL,
  operation_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  KEY idx_resource_operations_resource (resource_id),
  KEY idx_resource_operations_time (operation_at),
  CONSTRAINT fk_resource_operations_resource
    FOREIGN KEY (resource_id) REFERENCES resources(id)
    ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS subscriptions (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id INT UNSIGNED NOT NULL,
  client_id VARCHAR(80) NULL,
  name VARCHAR(160) NOT NULL,
  category VARCHAR(120) NOT NULL,
  price DECIMAL(14,2) NOT NULL,
  period_months INT UNSIGNED NOT NULL,
  next_billing DATE NOT NULL,
  is_paused TINYINT(1) NOT NULL DEFAULT 0,
  last_charged_at DATE NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  KEY idx_subscriptions_user (user_id),
  KEY idx_subscriptions_next_billing (next_billing),
  UNIQUE KEY uniq_subscriptions_user_client (user_id, client_id),
  CONSTRAINT fk_subscriptions_user
    FOREIGN KEY (user_id) REFERENCES users(id)
    ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS finance_operations (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id INT UNSIGNED NOT NULL,
  client_id VARCHAR(80) NULL,
  is_income TINYINT(1) NOT NULL,
  amount DECIMAL(14,2) NOT NULL,
  category VARCHAR(120) NOT NULL,
  operation_date DATE NOT NULL,
  description VARCHAR(255) NOT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  KEY idx_finance_operations_user (user_id),
  KEY idx_finance_operations_date (operation_date),
  KEY idx_finance_operations_category (category),
  UNIQUE KEY uniq_finance_ops_user_client (user_id, client_id),
  CONSTRAINT fk_finance_operations_user
    FOREIGN KEY (user_id) REFERENCES users(id)
    ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS budget_plans (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id INT UNSIGNED NOT NULL,
  category VARCHAR(120) NOT NULL,
  planned_amount DECIMAL(14,2) NOT NULL DEFAULT 0,
  period_month CHAR(7) NOT NULL COMMENT 'Format: YYYY-MM',
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uniq_budget_user_category_month (user_id, category, period_month),
  KEY idx_budget_user_month (user_id, period_month),
  CONSTRAINT fk_budget_plans_user
    FOREIGN KEY (user_id) REFERENCES users(id)
    ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS calendar_notes (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id INT UNSIGNED NOT NULL,
  client_id VARCHAR(80) NULL,
  note_date DATE NOT NULL,
  note_text TEXT NOT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  KEY idx_calendar_notes_user_date (user_id, note_date),
  UNIQUE KEY uniq_calendar_notes_user_client (user_id, client_id),
  CONSTRAINT fk_calendar_notes_user
    FOREIGN KEY (user_id) REFERENCES users(id)
    ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- If tables already existed before this version, run schema on a fresh DB
-- or apply equivalent ALTER TABLE migration manually.
