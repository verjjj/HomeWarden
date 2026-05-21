-- Выполни в phpMyAdmin, если БД создавалась до появления client_id.
USE homewarden_db;

ALTER TABLE resources ADD COLUMN client_id VARCHAR(80) NULL;
ALTER TABLE subscriptions ADD COLUMN client_id VARCHAR(80) NULL;
ALTER TABLE finance_operations ADD COLUMN client_id VARCHAR(80) NULL;
ALTER TABLE calendar_notes ADD COLUMN client_id VARCHAR(80) NULL;

-- Если индекс уже есть, эти строки можно пропустить.
ALTER TABLE resources ADD UNIQUE KEY uniq_resources_user_client (user_id, client_id);
ALTER TABLE subscriptions ADD UNIQUE KEY uniq_subscriptions_user_client (user_id, client_id);
ALTER TABLE finance_operations ADD UNIQUE KEY uniq_finance_ops_user_client (user_id, client_id);
ALTER TABLE calendar_notes ADD UNIQUE KEY uniq_calendar_notes_user_client (user_id, client_id);
