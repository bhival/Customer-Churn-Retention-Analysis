CREATE DATABASE IF NOT EXISTS connectsphere CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE connectsphere;

CREATE TABLE IF NOT EXISTS users (
    user_id VARCHAR(20) NOT NULL PRIMARY KEY,
    signup_date DATETIME NOT NULL,
    age INT NOT NULL,
    gender VARCHAR(40) NOT NULL,
    city VARCHAR(50) NOT NULL,
    acquisition_channel VARCHAR(50) NOT NULL,
    platform VARCHAR(20) NOT NULL,
    device_segment VARCHAR(50) NOT NULL,
    email_verified BOOLEAN NOT NULL,
    profile_completion_pct INT NOT NULL,
    marketing_opt_in BOOLEAN NOT NULL
);

CREATE TABLE IF NOT EXISTS app_events (
    event_id VARCHAR(20) NOT NULL PRIMARY KEY,
    user_id VARCHAR(20) NOT NULL,
    session_id VARCHAR(50) NOT NULL,
    event_timestamp DATETIME NOT NULL,
    event_name VARCHAR(80) NOT NULL,
    duration_seconds DOUBLE NULL,
    platform VARCHAR(20) NOT NULL,
    screen_name VARCHAR(50) NOT NULL,
    FOREIGN KEY (user_id) REFERENCES users(user_id),
    INDEX idx_events_user_date (user_id, event_timestamp),
    INDEX idx_events_date (event_timestamp)
);

CREATE TABLE IF NOT EXISTS subscriptions (
    subscription_id VARCHAR(20) NOT NULL PRIMARY KEY,
    user_id VARCHAR(20) NOT NULL,
    plan_name VARCHAR(50) NOT NULL,
    start_date DATETIME NOT NULL,
    end_date DATETIME NOT NULL,
    subscription_status VARCHAR(20) NOT NULL,
    auto_renew BOOLEAN NOT NULL,
    price_inr DECIMAL(12,2) NOT NULL,
    cancellation_date DATETIME NULL,
    billing_cycle VARCHAR(20) NOT NULL,
    FOREIGN KEY (user_id) REFERENCES users(user_id),
    INDEX idx_subscriptions_user_start (user_id, start_date)
);

CREATE TABLE IF NOT EXISTS transactions (
    transaction_id VARCHAR(20) NOT NULL PRIMARY KEY,
    subscription_id VARCHAR(20) NOT NULL,
    user_id VARCHAR(20) NOT NULL,
    transaction_date DATETIME NOT NULL,
    amount_inr DECIMAL(12,2) NOT NULL,
    currency CHAR(3) NOT NULL,
    payment_method VARCHAR(40) NOT NULL,
    payment_status VARCHAR(20) NOT NULL,
    transaction_type VARCHAR(50) NOT NULL,
    payment_reference VARCHAR(50) NOT NULL,
    FOREIGN KEY (user_id) REFERENCES users(user_id),
    FOREIGN KEY (subscription_id) REFERENCES subscriptions(subscription_id),
    INDEX idx_transactions_user_date (user_id, transaction_date)
);

CREATE TABLE IF NOT EXISTS support_tickets (
    ticket_id VARCHAR(20) NOT NULL PRIMARY KEY,
    user_id VARCHAR(20) NOT NULL,
    ticket_created_at DATETIME NOT NULL,
    ticket_category VARCHAR(80) NOT NULL,
    priority VARCHAR(20) NOT NULL,
    ticket_status VARCHAR(20) NOT NULL,
    resolution_time_hours DOUBLE NULL,
    support_channel VARCHAR(40) NOT NULL,
    support_rating DOUBLE NULL,
    FOREIGN KEY (user_id) REFERENCES users(user_id)
);

CREATE TABLE IF NOT EXISTS user_feedback (
    feedback_id VARCHAR(20) NOT NULL PRIMARY KEY,
    user_id VARCHAR(20) NOT NULL,
    feedback_date DATETIME NOT NULL,
    feedback_source VARCHAR(80) NOT NULL,
    rating_1_to_5 DOUBLE NULL,
    nps_score INT NOT NULL,
    feedback_text TEXT NOT NULL,
    platform VARCHAR(20) NOT NULL,
    FOREIGN KEY (user_id) REFERENCES users(user_id)
);

CREATE TABLE IF NOT EXISTS notifications (
    notification_id VARCHAR(20) NOT NULL PRIMARY KEY,
    user_id VARCHAR(20) NOT NULL,
    sent_at DATETIME NOT NULL,
    notification_type VARCHAR(80) NOT NULL,
    delivered BOOLEAN NOT NULL,
    opened BOOLEAN NULL,
    opened_at DATETIME NULL,
    channel VARCHAR(20) NOT NULL,
    FOREIGN KEY (user_id) REFERENCES users(user_id)
);

CREATE TABLE IF NOT EXISTS user_churn_labels (
    user_id VARCHAR(20) NOT NULL PRIMARY KEY,
    observation_end_date DATE NOT NULL,
    last_activity_at DATETIME NOT NULL,
    days_since_last_activity INT NOT NULL,
    engagement_churn_30d BOOLEAN NOT NULL,
    paid_subscription_churn BOOLEAN NOT NULL,
    latest_subscription_status VARCHAR(30) NOT NULL,
    subscription_churn_date DATETIME NULL,
    FOREIGN KEY (user_id) REFERENCES users(user_id)
);

