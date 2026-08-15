-- Migration 013: Add missing fields to user_profiles

ALTER TABLE user_profiles
ADD COLUMN IF NOT EXISTS avatar_url TEXT,
ADD COLUMN IF NOT EXISTS legal_first_name VARCHAR(100),
ADD COLUMN IF NOT EXISTS legal_last_name VARCHAR(100),
ADD COLUMN IF NOT EXISTS phone VARCHAR(20),
ADD COLUMN IF NOT EXISTS bio TEXT;
