-- Nexus App Database Schema
-- PostgreSQL 14+

-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Users table
CREATE TABLE users (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    phone_number VARCHAR(20) UNIQUE NOT NULL,
    email VARCHAR(255) UNIQUE,
    full_name VARCHAR(255) NOT NULL,
    username VARCHAR(50) UNIQUE,
    profile_picture_url TEXT,
    
    -- Biometric & Security
    biometric_enabled BOOLEAN DEFAULT false,
    face_id_enabled BOOLEAN DEFAULT false,
    two_factor_enabled BOOLEAN DEFAULT false,
    
    -- Banking
    plaid_access_token TEXT,
    plaid_item_id TEXT,
    bank_account_linked BOOLEAN DEFAULT false,
    
    -- Preferences
    notification_settings JSONB DEFAULT '{"reminders": true, "payments": true, "groups": true}',
    reminder_tone VARCHAR(50) DEFAULT 'chill', -- 'chill', 'firm', 'joker'
    
    -- Metadata
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    last_login_at TIMESTAMP,
    is_active BOOLEAN DEFAULT true,
    
    CONSTRAINT valid_phone CHECK (phone_number ~ '^\+[1-9]\d{1,14}$')
);

-- Groups table
CREATE TABLE groups (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name VARCHAR(255) NOT NULL,
    description TEXT,
    avatar_url TEXT,
    group_type VARCHAR(50) DEFAULT 'general', -- 'roommates', 'trip', 'project', 'general'
    
    -- Settings
    auto_settle_enabled BOOLEAN DEFAULT false,
    currency VARCHAR(3) DEFAULT 'USD',
    
    -- Metadata
    created_by UUID REFERENCES users(id) ON DELETE SET NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    is_active BOOLEAN DEFAULT true
);

-- Group members (junction table)
CREATE TABLE group_members (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    group_id UUID REFERENCES groups(id) ON DELETE CASCADE,
    user_id UUID REFERENCES users(id) ON DELETE CASCADE,
    
    role VARCHAR(50) DEFAULT 'member', -- 'admin', 'member'
    nickname VARCHAR(100), -- Custom name in this group
    
    joined_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    is_active BOOLEAN DEFAULT true,
    
    UNIQUE(group_id, user_id)
);

-- Expenses table
CREATE TABLE expenses (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    group_id UUID REFERENCES groups(id) ON DELETE CASCADE,
    paid_by UUID REFERENCES users(id) ON DELETE SET NULL,
    
    -- Expense details
    description VARCHAR(500) NOT NULL,
    total_amount DECIMAL(10, 2) NOT NULL CHECK (total_amount > 0),
    currency VARCHAR(3) DEFAULT 'USD',
    category VARCHAR(100), -- 'food', 'rent', 'utilities', 'entertainment', etc.
    
    -- Receipt data
    receipt_url TEXT,
    receipt_items JSONB, -- Structured data from OCR
    
    -- Split method
    split_method VARCHAR(50) DEFAULT 'equal', -- 'equal', 'percentage', 'amount', 'shares'
    split_data JSONB, -- Details of who owes what
    
    -- Payment
    is_settled BOOLEAN DEFAULT false,
    settled_at TIMESTAMP,
    payment_method VARCHAR(50), -- 'virtual_card', 'manual', 'auto_settle'
    
    -- Metadata
    expense_date DATE DEFAULT CURRENT_DATE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    notes TEXT
);

-- Individual expense shares
CREATE TABLE expense_shares (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    expense_id UUID REFERENCES expenses(id) ON DELETE CASCADE,
    user_id UUID REFERENCES users(id) ON DELETE CASCADE,
    
    amount DECIMAL(10, 2) NOT NULL CHECK (amount >= 0),
    is_paid BOOLEAN DEFAULT false,
    paid_at TIMESTAMP,
    
    -- For itemized splits
    items JSONB, -- Array of specific items this person owes for
    
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    UNIQUE(expense_id, user_id)
);

-- Transactions (actual money movements)
CREATE TABLE transactions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    
    from_user_id UUID REFERENCES users(id) ON DELETE SET NULL,
    to_user_id UUID REFERENCES users(id) ON DELETE SET NULL,
    
    amount DECIMAL(10, 2) NOT NULL CHECK (amount > 0),
    currency VARCHAR(3) DEFAULT 'USD',
    
    -- Related expense
    expense_id UUID REFERENCES expenses(id) ON DELETE SET NULL,
    
    -- Payment provider details
    payment_provider VARCHAR(50), -- 'stripe', 'plaid', 'manual'
    provider_transaction_id TEXT,
    provider_fee DECIMAL(10, 2) DEFAULT 0,
    
    status VARCHAR(50) DEFAULT 'pending', -- 'pending', 'completed', 'failed', 'refunded'
    
    -- Metadata
    transaction_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    completed_at TIMESTAMP,
    
    notes TEXT,
    
    CONSTRAINT valid_users CHECK (from_user_id != to_user_id)
);

-- Virtual cards (for Instant-Settle feature)
CREATE TABLE virtual_cards (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID REFERENCES users(id) ON DELETE CASCADE,
    group_id UUID REFERENCES groups(id) ON DELETE CASCADE,
    
    -- Card details (encrypted in practice)
    card_number_last4 VARCHAR(4),
    card_provider VARCHAR(50) DEFAULT 'stripe', -- 'stripe', 'marqeta'
    provider_card_id TEXT UNIQUE,
    
    -- Status
    is_active BOOLEAN DEFAULT true,
    is_locked BOOLEAN DEFAULT false,
    
    -- Limits
    daily_limit DECIMAL(10, 2),
    monthly_limit DECIMAL(10, 2),
    
    -- Apple/Google Pay
    apple_pay_enabled BOOLEAN DEFAULT false,
    google_pay_enabled BOOLEAN DEFAULT false,
    
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    expires_at TIMESTAMP,
    
    UNIQUE(user_id, group_id)
);

-- Payment reminders (for Negotiator Bot)
CREATE TABLE payment_reminders (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    
    expense_share_id UUID REFERENCES expense_shares(id) ON DELETE CASCADE,
    user_id UUID REFERENCES users(id) ON DELETE CASCADE,
    
    reminder_tone VARCHAR(50) DEFAULT 'chill',
    message TEXT,
    
    sent_at TIMESTAMP,
    is_sent BOOLEAN DEFAULT false,
    
    scheduled_for TIMESTAMP,
    
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Credit building records
CREATE TABLE credit_reports (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID REFERENCES users(id) ON DELETE CASCADE,
    
    report_month DATE NOT NULL, -- First day of month
    
    -- Payment data
    on_time_payments INTEGER DEFAULT 0,
    late_payments INTEGER DEFAULT 0,
    total_amount_paid DECIMAL(10, 2) DEFAULT 0,
    
    -- Reported to bureaus
    reported_to_experian BOOLEAN DEFAULT false,
    reported_at TIMESTAMP,
    
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    UNIQUE(user_id, report_month)
);

-- Analytics for "Spending Wrapped"
CREATE TABLE spending_analytics (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID REFERENCES users(id) ON DELETE CASCADE,
    
    period_type VARCHAR(20) DEFAULT 'monthly', -- 'monthly', 'yearly'
    period_start DATE NOT NULL,
    period_end DATE NOT NULL,
    
    -- Stats
    total_spent DECIMAL(10, 2) DEFAULT 0,
    total_received DECIMAL(10, 2) DEFAULT 0,
    
    category_breakdown JSONB, -- { "food": 200, "rent": 1000, ... }
    top_categories TEXT[], -- ["tacos", "coffee", "uber"]
    
    -- Fun stats
    most_frequent_expense TEXT,
    largest_single_expense DECIMAL(10, 2),
    average_expense DECIMAL(10, 2),
    
    -- Social comparison (anonymized)
    percentile_rank INTEGER, -- "Top 1% of taco lovers"
    
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    UNIQUE(user_id, period_start, period_end)
);

-- Notifications
CREATE TABLE notifications (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID REFERENCES users(id) ON DELETE CASCADE,
    
    notification_type VARCHAR(50) NOT NULL, -- 'payment_reminder', 'payment_received', 'expense_added'
    title VARCHAR(255) NOT NULL,
    message TEXT NOT NULL,
    
    -- Deep linking
    action_type VARCHAR(50), -- 'view_expense', 'pay_now', 'view_group'
    action_data JSONB,
    
    is_read BOOLEAN DEFAULT false,
    read_at TIMESTAMP,
    
    sent_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    -- Push notification
    push_sent BOOLEAN DEFAULT false,
    push_sent_at TIMESTAMP
);

-- Indexes for performance
CREATE INDEX idx_users_phone ON users(phone_number);
CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_group_members_user ON group_members(user_id);
CREATE INDEX idx_group_members_group ON group_members(group_id);
CREATE INDEX idx_expenses_group ON expenses(group_id);
CREATE INDEX idx_expenses_paid_by ON expenses(paid_by);
CREATE INDEX idx_expense_shares_user ON expense_shares(user_id);
CREATE INDEX idx_expense_shares_expense ON expense_shares(expense_id);
CREATE INDEX idx_transactions_from_user ON transactions(from_user_id);
CREATE INDEX idx_transactions_to_user ON transactions(to_user_id);
CREATE INDEX idx_notifications_user ON notifications(user_id);
CREATE INDEX idx_notifications_unread ON notifications(user_id, is_read) WHERE is_read = false;

-- Function to update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Triggers for updated_at
CREATE TRIGGER update_users_updated_at BEFORE UPDATE ON users
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_groups_updated_at BEFORE UPDATE ON groups
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_expenses_updated_at BEFORE UPDATE ON expenses
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_expense_shares_updated_at BEFORE UPDATE ON expense_shares
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
