-- =====================================================
-- Social Media Platform Database - Physical Implementation
-- Database: social_media_db
-- Schema: social_platform
-- =====================================================

-- Create database and schema

CREATE DATABASE IF NOT EXISTS social_media_db;

CREATE SCHEMA IF NOT EXISTS social_platform;

-- =====================================================
-- MAIN TABLES 
-- =====================================================

-- USER table: Core user account information
-- Stores authentication and basic user data
CREATE TABLE IF NOT EXISTS social_platform."user" (
    user_id SERIAL PRIMARY KEY,
    username VARCHAR(50) NOT NULL UNIQUE,
    email VARCHAR(255) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    last_login TIMESTAMP,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    CONSTRAINT chk_user_created_at CHECK (created_at > '2000-01-01'::DATE),
    CONSTRAINT chk_email_format CHECK (email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$')
);

COMMENT ON CONSTRAINT chk_user_created_at ON social_platform."user" IS 'Ensures user accounts are created after January 1, 2000';

-- SETTINGS table: Available system settings definitions
CREATE TABLE IF NOT EXISTS social_platform.settings (
    settings_id SERIAL PRIMARY KEY,
    setting_name VARCHAR(100) NOT NULL UNIQUE,
    setting_value TEXT NOT NULL,
    display_value TEXT,
    CONSTRAINT chk_setting_name_not_empty CHECK (TRIM(setting_name) != '')
);

COMMENT ON TABLE social_platform.settings IS 'Defines available system settings that users can configure';

-- USER_SETTINGS table: User-specific setting values
CREATE TABLE IF NOT EXISTS social_platform.user_settings (
    user_id INTEGER NOT NULL,
    settings_id INTEGER NOT NULL,
    setting_value TEXT NOT NULL,
    PRIMARY KEY (user_id, settings_id),
    CONSTRAINT fk_us_user FOREIGN KEY (user_id) 
        REFERENCES social_platform."user"(user_id) ON DELETE CASCADE,
    CONSTRAINT fk_us_settings FOREIGN KEY (settings_id) 
        REFERENCES social_platform.settings(settings_id) ON DELETE CASCADE,
    CONSTRAINT uk_user_setting UNIQUE (user_id, settings_id)
);

COMMENT ON TABLE social_platform.user_settings IS 'Stores user-specific values for available settings';

-- USER_PROFILE table: Extended user information
CREATE TABLE IF NOT EXISTS social_platform.user_profile (
    profile_id SERIAL PRIMARY KEY,
    user_id INTEGER NOT NULL UNIQUE,
    profile_pic VARCHAR(255),
    bio TEXT,
    first_name VARCHAR(100),
    last_name VARCHAR(100),
    date_of_birth DATE,
    gender VARCHAR(20),
    phone_number VARCHAR(20),
    website_url VARCHAR(255),
    hometown VARCHAR(100),
    occupation VARCHAR(100),
    education VARCHAR(255),
    CONSTRAINT fk_profile_user FOREIGN KEY (user_id) 
        REFERENCES social_platform."user"(user_id) ON DELETE CASCADE,
    CONSTRAINT chk_gender CHECK (gender IN ('Male', 'Female', 'Non-binary', 'Other', 'Prefer not to say')),
    CONSTRAINT chk_dob CHECK (date_of_birth > '1900-01-01'::DATE AND date_of_birth < CURRENT_DATE)
);

COMMENT ON TABLE social_platform.user_profile IS 'Extended profile information for users';
COMMENT ON CONSTRAINT chk_gender ON social_platform.user_profile IS 'Restricts gender to specific allowed values';

-- BLOCKED_USER table: User blocking relationships
CREATE TABLE IF NOT EXISTS social_platform.blocked_user (
    blocker_id INTEGER NOT NULL,
    blocked_id INTEGER NOT NULL,
    reason VARCHAR(255),
    PRIMARY KEY (blocker_id, blocked_id),
    CONSTRAINT fk_blocker FOREIGN KEY (blocker_id) 
        REFERENCES social_platform."user"(user_id) ON DELETE CASCADE,
    CONSTRAINT fk_blocked FOREIGN KEY (blocked_id) 
        REFERENCES social_platform."user"(user_id) ON DELETE CASCADE,
    CONSTRAINT chk_no_self_block CHECK (blocker_id != blocked_id),
    CONSTRAINT uk_block_pair UNIQUE (blocker_id, blocked_id)
);

COMMENT ON TABLE social_platform.blocked_user IS 'Tracks which users have blocked other users';
COMMENT ON CONSTRAINT chk_no_self_block ON social_platform.blocked_user IS 'Prevents users from blocking themselves';

-- USER_LOCATION table: Geographic information
CREATE TABLE IF NOT EXISTS social_platform.user_location (
    location_id SERIAL PRIMARY KEY,
    user_id INTEGER NOT NULL,
    latitude DECIMAL(10, 8),
    longitude DECIMAL(11, 8),
    address VARCHAR(255),
    city VARCHAR(100),
    country VARCHAR(100),
    timezone VARCHAR(50),
    CONSTRAINT fk_location_user FOREIGN KEY (user_id) 
        REFERENCES social_platform."user"(user_id) ON DELETE CASCADE,
    CONSTRAINT chk_latitude CHECK (latitude >= -90 AND latitude <= 90),
    CONSTRAINT chk_longitude CHECK (longitude >= -180 AND longitude <= 180)
);

COMMENT ON TABLE social_platform.user_location IS 'Geographic location data for users';
COMMENT ON CONSTRAINT chk_latitude ON social_platform.user_location IS 'Ensures latitude is within valid range (-90 to 90)';

-- HASHTAG table: Reusable hashtags
CREATE TABLE IF NOT EXISTS social_platform.hashtag (
    hashtag_id SERIAL PRIMARY KEY,
    hashtag_name VARCHAR(100) NOT NULL UNIQUE,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_hashtag_format CHECK (hashtag_name ~* '^[a-zA-Z0-9_]+$')
);

COMMENT ON TABLE social_platform.hashtag IS 'Unique hashtags used across posts';

-- NOTIFICATION_TYPE table: Categories of notifications
CREATE TABLE IF NOT EXISTS social_platform.notification_type (
    type_id SERIAL PRIMARY KEY,
    type_name VARCHAR(50) NOT NULL UNIQUE,
    description TEXT,
    icon VARCHAR(50)
);

COMMENT ON TABLE social_platform.notification_type IS 'Defines different types of notifications';

-- =====================================================
-- CONTENT TABLES
-- =====================================================

-- POST table: User-generated posts
CREATE TABLE IF NOT EXISTS social_platform.post (
    post_id SERIAL PRIMARY KEY,
    user_id INTEGER NOT NULL,
    content TEXT,
    post_type VARCHAR(50) NOT NULL DEFAULT 'text',
    privacy_setting VARCHAR(20) NOT NULL DEFAULT 'public',
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP,
    engagement_score INTEGER DEFAULT 0,
    location_name VARCHAR(255),
    is_pinned BOOLEAN DEFAULT FALSE,
    longitude DECIMAL(11, 8),
    latitude DECIMAL(10, 8),
    is_edited BOOLEAN DEFAULT FALSE,
    comment_disabled BOOLEAN DEFAULT FALSE,
    CONSTRAINT fk_post_user FOREIGN KEY (user_id) 
        REFERENCES social_platform."user"(user_id) ON DELETE CASCADE,
    CONSTRAINT chk_post_created_at CHECK (created_at > '2000-01-01'::DATE),
    CONSTRAINT chk_privacy CHECK (privacy_setting IN ('public', 'private', 'friends')),
    CONSTRAINT chk_engagement_score CHECK (engagement_score >= 0)
);

COMMENT ON TABLE social_platform.post IS 'User-generated content posts';
COMMENT ON CONSTRAINT chk_engagement_score ON social_platform.post IS 'Engagement score cannot be negative';

-- POST_HASHTAG table: Many-to-many relationship between posts and hashtags
CREATE TABLE IF NOT EXISTS social_platform.post_hashtag (
    hashtag_id INTEGER NOT NULL,
    post_id INTEGER NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (hashtag_id, post_id),
    CONSTRAINT fk_ph_hashtag FOREIGN KEY (hashtag_id) 
        REFERENCES social_platform.hashtag(hashtag_id) ON DELETE CASCADE,
    CONSTRAINT fk_ph_post FOREIGN KEY (post_id) 
        REFERENCES social_platform.post(post_id) ON DELETE CASCADE
);

COMMENT ON TABLE social_platform.post_hashtag IS 'Associates hashtags with posts';

-- POST_LIKE table: User likes on posts (renamed from my diagram table's LIKE to avoid SQL keyword)
CREATE TABLE IF NOT EXISTS social_platform.post_like (
    like_id SERIAL PRIMARY KEY,
    user_id INTEGER NOT NULL,
    post_id INTEGER NOT NULL,
    reaction_type VARCHAR(50) DEFAULT 'like',
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_like_user FOREIGN KEY (user_id) 
        REFERENCES social_platform."user"(user_id) ON DELETE CASCADE,
    CONSTRAINT fk_like_post FOREIGN KEY (post_id) 
        REFERENCES social_platform.post(post_id) ON DELETE CASCADE,
    CONSTRAINT uk_user_post_like UNIQUE (user_id, post_id)
);

COMMENT ON TABLE social_platform.post_like IS 'User reactions/likes on posts';

-- COMMENT table: Comments on posts
CREATE TABLE IF NOT EXISTS social_platform.comment (
    comment_id SERIAL PRIMARY KEY,
    post_id INTEGER NOT NULL,
    user_id INTEGER NOT NULL,
    parent_comment_id INTEGER,
    content TEXT NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP,
    is_edited BOOLEAN DEFAULT FALSE,
    CONSTRAINT fk_comment_post FOREIGN KEY (post_id) 
        REFERENCES social_platform.post(post_id) ON DELETE CASCADE,
    CONSTRAINT fk_comment_user FOREIGN KEY (user_id) 
        REFERENCES social_platform."user"(user_id) ON DELETE CASCADE,
    CONSTRAINT fk_parent_comment FOREIGN KEY (parent_comment_id) 
        REFERENCES social_platform.comment(comment_id) ON DELETE CASCADE,
    CONSTRAINT chk_comment_created_at CHECK (created_at > '2000-01-01'::DATE)
);

COMMENT ON TABLE social_platform.comment IS 'User comments on posts, supports nested replies';

-- POST_MEDIA table: Media attachments for posts
CREATE TABLE IF NOT EXISTS social_platform.post_media (
    media_id SERIAL PRIMARY KEY,
    post_id INTEGER NOT NULL,
    media_type VARCHAR(50) NOT NULL,
    media_url TEXT NOT NULL,
    thumbnail_url TEXT,
    media_order INTEGER,
    caption TEXT,
    duration INTEGER,
    uploaded_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_media_post FOREIGN KEY (post_id) 
        REFERENCES social_platform.post(post_id) ON DELETE CASCADE,
    CONSTRAINT chk_media_type CHECK (media_type IN ('image', 'video', 'audio', 'document'))
);

COMMENT ON TABLE social_platform.post_media IS 'Media files attached to posts';

-- STORY table: Temporary user stories
CREATE TABLE IF NOT EXISTS social_platform.story (
    story_id SERIAL PRIMARY KEY,
    user_id INTEGER NOT NULL,
    media_type VARCHAR(50) NOT NULL,
    media_url TEXT NOT NULL,
    caption TEXT,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    expires_at TIMESTAMP NOT NULL,
    CONSTRAINT fk_story_user FOREIGN KEY (user_id) 
        REFERENCES social_platform."user"(user_id) ON DELETE CASCADE,
    CONSTRAINT chk_story_media CHECK (media_type IN ('image', 'video'))
);

COMMENT ON TABLE social_platform.story IS 'Temporary stories that expire after 24 hours';

-- =====================================================
-- INTERACTION TABLES
-- =====================================================

-- FOLLOW table: User following relationships
CREATE TABLE IF NOT EXISTS social_platform.follow (
    follower_id INTEGER NOT NULL,
    following_id INTEGER NOT NULL,
    followed_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    status VARCHAR(20) DEFAULT 'active',
    notification_enabled BOOLEAN DEFAULT TRUE,
    PRIMARY KEY (follower_id, following_id),
    CONSTRAINT fk_follower FOREIGN KEY (follower_id) 
        REFERENCES social_platform."user"(user_id) ON DELETE CASCADE,
    CONSTRAINT fk_following FOREIGN KEY (following_id) 
        REFERENCES social_platform."user"(user_id) ON DELETE CASCADE,
    CONSTRAINT chk_no_self_follow CHECK (follower_id != following_id),
    CONSTRAINT uk_follow_pair UNIQUE (follower_id, following_id)
);

COMMENT ON TABLE social_platform.follow IS 'Tracks user following relationships';

-- NOTIFICATION table: User notifications
CREATE TABLE IF NOT EXISTS social_platform.notification (
    notification_id SERIAL PRIMARY KEY,
    user_id INTEGER NOT NULL,
    type_id INTEGER NOT NULL,
    actor_id INTEGER,
    post_id INTEGER,
    comment_id INTEGER,
    content TEXT NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    action_url TEXT,
    is_read BOOLEAN DEFAULT FALSE,
    CONSTRAINT fk_notif_user FOREIGN KEY (user_id) 
        REFERENCES social_platform."user"(user_id) ON DELETE CASCADE,
    CONSTRAINT fk_notif_type FOREIGN KEY (type_id) 
        REFERENCES social_platform.notification_type(type_id) ON DELETE CASCADE,
    CONSTRAINT fk_notif_actor FOREIGN KEY (actor_id) 
        REFERENCES social_platform."user"(user_id) ON DELETE CASCADE,
    CONSTRAINT fk_notif_post FOREIGN KEY (post_id) 
        REFERENCES social_platform.post(post_id) ON DELETE CASCADE,
    CONSTRAINT fk_notif_comment FOREIGN KEY (comment_id) 
        REFERENCES social_platform.comment(comment_id) ON DELETE CASCADE
);

COMMENT ON TABLE social_platform.notification IS 'User notifications for various activities';

-- POST_VIEW table: Tracks post views
CREATE TABLE IF NOT EXISTS social_platform.post_view (
    post_id INTEGER NOT NULL,
    user_id INTEGER NOT NULL,
    viewed_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (post_id, user_id),
    CONSTRAINT fk_pv_post FOREIGN KEY (post_id) 
        REFERENCES social_platform.post(post_id) ON DELETE CASCADE,
    CONSTRAINT fk_pv_user FOREIGN KEY (user_id) 
        REFERENCES social_platform."user"(user_id) ON DELETE CASCADE
);

COMMENT ON TABLE social_platform.post_view IS 'Tracks which users have viewed which posts';

-- STORY_VIEW table: Tracks story views
CREATE TABLE IF NOT EXISTS social_platform.story_view (
    story_id INTEGER NOT NULL,
    viewer_id INTEGER NOT NULL,
    viewed_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (story_id, viewer_id),
    CONSTRAINT fk_sv_story FOREIGN KEY (story_id) 
        REFERENCES social_platform.story(story_id) ON DELETE CASCADE,
    CONSTRAINT fk_sv_viewer FOREIGN KEY (viewer_id) 
        REFERENCES social_platform."user"(user_id) ON DELETE CASCADE
);

COMMENT ON TABLE social_platform.story_view IS 'Tracks which users have viewed which stories';

-- =====================================================
-- MESSAGING TABLES
-- =====================================================

-- CONVERSATION table: Chat conversations
CREATE TABLE IF NOT EXISTS social_platform.conversation (
    conversation_id SERIAL PRIMARY KEY,
    conversation_type VARCHAR(20) NOT NULL DEFAULT 'direct',
    conversation_name VARCHAR(255),
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_conv_type CHECK (conversation_type IN ('direct', 'group'))
);

COMMENT ON TABLE social_platform.conversation IS 'Chat conversations between users';

-- CONVERSATION_PARTICIPANT table: Users in conversations
CREATE TABLE IF NOT EXISTS social_platform.conversation_participant (
    conversation_id INTEGER NOT NULL,
    user_id INTEGER NOT NULL,
    joined_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    last_read_at TIMESTAMP,
    is_admin BOOLEAN DEFAULT FALSE,
    notifications_enabled BOOLEAN DEFAULT TRUE,
    PRIMARY KEY (conversation_id, user_id),
    CONSTRAINT fk_cp_conversation FOREIGN KEY (conversation_id) 
        REFERENCES social_platform.conversation(conversation_id) ON DELETE CASCADE,
    CONSTRAINT fk_cp_user FOREIGN KEY (user_id) 
        REFERENCES social_platform."user"(user_id) ON DELETE CASCADE,
    CONSTRAINT uk_conv_participant UNIQUE (conversation_id, user_id)
);

COMMENT ON TABLE social_platform.conversation_participant IS 'Links users to conversations they participate in';

-- MESSAGE table: Individual messages in conversations
CREATE TABLE IF NOT EXISTS social_platform.message (
    message_id SERIAL PRIMARY KEY,
    conversation_id INTEGER NOT NULL,
    sender_id INTEGER NOT NULL,
    content TEXT,
    message_type VARCHAR(50) DEFAULT 'text',
    sent_time TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    is_read BOOLEAN DEFAULT FALSE,
    CONSTRAINT fk_msg_conversation FOREIGN KEY (conversation_id) 
        REFERENCES social_platform.conversation(conversation_id) ON DELETE CASCADE,
    CONSTRAINT fk_msg_sender FOREIGN KEY (sender_id) 
        REFERENCES social_platform."user"(user_id) ON DELETE CASCADE,
    CONSTRAINT chk_msg_type CHECK (message_type IN ('text', 'image', 'video', 'audio', 'file'))
);

COMMENT ON TABLE social_platform.message IS 'Individual messages within conversations';

-- =====================================================
-- POPULATE TABLES WITH RANDOM DATA
-- =====================================================

-- Insert users (parent table first)
INSERT INTO social_platform."user" (username, email, password_hash, created_at, is_active)
VALUES 
    ('john_doe', 'john.doe@email.com', '$2a$10$abcdefghijklmnopqrstuv', '2023-01-15 10:30:00', TRUE),
    ('jane_smith', 'jane.smith@email.com', '$2a$10$wxyzabcdefghijklmnopqr', '2023-02-20 14:45:00', TRUE),
    ('mike_wilson', 'mike.wilson@email.com', '$2a$10$123456789abcdefghijklm', '2023-03-10 09:15:00', TRUE),
    ('sarah_jones', 'sarah.jones@email.com', '$2a$10$nopqrstuvwxyz123456789', '2023-04-05 16:20:00', TRUE),
    ('david_brown', 'david.brown@email.com', '$2a$10$abcd1234efgh5678ijkl90', '2023-05-12 11:00:00', TRUE)
ON CONFLICT (username) DO NOTHING;

-- Insert available settings
INSERT INTO social_platform.settings (setting_name, setting_value, display_value)
VALUES 
    ('theme', 'light', 'Light Theme'),
    ('language', 'en', 'English'),
    ('notifications', 'true', 'Enable Notifications'),
    ('privacy_mode', 'public', 'Public Profile')
ON CONFLICT (setting_name) DO NOTHING;

-- Insert user-specific settings (FIXED: using correct columns)
INSERT INTO social_platform.user_settings (user_id, settings_id, setting_value)
SELECT u.user_id, s.settings_id, 
    CASE 
        WHEN s.setting_name = 'theme' THEN 'dark'
        WHEN s.setting_name = 'language' THEN 'en'
        WHEN s.setting_name = 'notifications' THEN 'true'
        ELSE s.setting_value
    END
FROM social_platform."user" u
CROSS JOIN social_platform.settings s
WHERE NOT EXISTS (
    SELECT 1 FROM social_platform.user_settings us 
    WHERE us.user_id = u.user_id AND us.settings_id = s.settings_id
);

-- Insert user profiles
INSERT INTO social_platform.user_profile (user_id, first_name, last_name, bio, gender, date_of_birth)
SELECT 
    user_id,
    CASE 
        WHEN username = 'john_doe' THEN 'John'
        WHEN username = 'jane_smith' THEN 'Jane'
        WHEN username = 'mike_wilson' THEN 'Mike'
        WHEN username = 'sarah_jones' THEN 'Sarah'
        WHEN username = 'david_brown' THEN 'David'
    END,
    CASE 
        WHEN username = 'john_doe' THEN 'Doe'
        WHEN username = 'jane_smith' THEN 'Smith'
        WHEN username = 'mike_wilson' THEN 'Wilson'
        WHEN username = 'sarah_jones' THEN 'Jones'
        WHEN username = 'david_brown' THEN 'Brown'
    END,
    'Love to share my thoughts!',
    CASE WHEN username IN ('john_doe', 'mike_wilson', 'david_brown') THEN 'Male' ELSE 'Female' END,
    DATE '1990-01-01' + (RANDOM() * 10000)::INTEGER
FROM social_platform."user"
WHERE NOT EXISTS (
    SELECT 1 FROM social_platform.user_profile up WHERE up.user_id = social_platform."user".user_id
);

-- Insert hashtags
INSERT INTO social_platform.hashtag (hashtag_name, created_at)
VALUES 
    ('travel', '2023-01-01 00:00:00'),
    ('food', '2023-01-01 00:00:00'),
    ('technology', '2023-01-01 00:00:00'),
    ('fitness', '2023-01-01 00:00:00'),
    ('photography', '2023-01-01 00:00:00')
ON CONFLICT (hashtag_name) DO NOTHING;

-- Insert notification types
INSERT INTO social_platform.notification_type (type_name, description, icon)
VALUES 
    ('like', 'Someone liked your post', 'heart'),
    ('comment', 'New comment on your post', 'message'),
    ('follow', 'New follower', 'user-plus'),
    ('mention', 'Someone mentioned you', 'at-sign')
ON CONFLICT (type_name) DO NOTHING;

-- Insert posts
INSERT INTO social_platform.post (user_id, content, post_type, created_at, engagement_score)
SELECT 
    u.user_id,
    'This is a sample post about ' || ht.hashtag_name,
    'text',
    CURRENT_TIMESTAMP - (RANDOM() * INTERVAL '30 days'),
    FLOOR(RANDOM() * 100)::INTEGER
FROM social_platform."user" u
CROSS JOIN social_platform.hashtag ht
WHERE ht.hashtag_id <= 2
ON CONFLICT DO NOTHING;

-- Insert post hashtags
INSERT INTO social_platform.post_hashtag (hashtag_id, post_id, created_at)
SELECT h.hashtag_id, p.post_id, p.created_at
FROM social_platform.post p
CROSS JOIN social_platform.hashtag h
WHERE h.hashtag_id <= 3
ON CONFLICT DO NOTHING;

-- Insert comments
INSERT INTO social_platform.comment (post_id, user_id, content, created_at)
SELECT 
    p.post_id,
    u.user_id,
    'Great post! Really enjoyed reading this.',
    p.created_at + INTERVAL '1 hour'
FROM social_platform.post p
CROSS JOIN social_platform."user" u
WHERE u.user_id != p.user_id
LIMIT 20
ON CONFLICT DO NOTHING;

-- Insert likes
INSERT INTO social_platform.post_like (user_id, post_id, created_at)
SELECT 
    u.user_id,
    p.post_id,
    p.created_at + INTERVAL '30 minutes'
FROM social_platform.post p
CROSS JOIN social_platform."user" u
WHERE u.user_id != p.user_id
ON CONFLICT (user_id, post_id) DO NOTHING;

-- Insert follows
INSERT INTO social_platform.follow (follower_id, following_id, followed_at)
SELECT 
    u1.user_id,
    u2.user_id,
    CURRENT_TIMESTAMP - (RANDOM() * INTERVAL '60 days')
FROM social_platform."user" u1
CROSS JOIN social_platform."user" u2
WHERE u1.user_id != u2.user_id
AND u1.user_id <= 3
ON CONFLICT (follower_id, following_id) DO NOTHING;

-- Insert conversations
INSERT INTO social_platform.conversation (conversation_type, conversation_name, created_at)
VALUES 
    ('direct', NULL, CURRENT_TIMESTAMP - INTERVAL '5 days'),
    ('group', 'Project Team', CURRENT_TIMESTAMP - INTERVAL '10 days')
ON CONFLICT DO NOTHING;

-- Insert conversation participants
INSERT INTO social_platform.conversation_participant (conversation_id, user_id, joined_at)
SELECT c.conversation_id, u.user_id, c.created_at
FROM social_platform.conversation c
CROSS JOIN social_platform."user" u
WHERE u.user_id <= 3
ON CONFLICT (conversation_id, user_id) DO NOTHING;

-- Insert messages
INSERT INTO social_platform.message (conversation_id, sender_id, content, sent_time)
SELECT 
    cp.conversation_id,
    cp.user_id,
    'Hello! How are you doing?',
    CURRENT_TIMESTAMP - (RANDOM() * INTERVAL '2 days')
FROM social_platform.conversation_participant cp
LIMIT 15
ON CONFLICT DO NOTHING;

-- =====================================================
-- STEP 8: ADD record_ts TO ALL TABLES
-- =====================================================

-- Add record_ts column to all tables
ALTER TABLE social_platform."user" ADD COLUMN IF NOT EXISTS record_ts DATE NOT NULL DEFAULT CURRENT_DATE;
ALTER TABLE social_platform.settings ADD COLUMN IF NOT EXISTS record_ts DATE NOT NULL DEFAULT CURRENT_DATE;
ALTER TABLE social_platform.user_settings ADD COLUMN IF NOT EXISTS record_ts DATE NOT NULL DEFAULT CURRENT_DATE;
ALTER TABLE social_platform.user_profile ADD COLUMN IF NOT EXISTS record_ts DATE NOT NULL DEFAULT CURRENT_DATE;
ALTER TABLE social_platform.blocked_user ADD COLUMN IF NOT EXISTS record_ts DATE NOT NULL DEFAULT CURRENT_DATE;
ALTER TABLE social_platform.user_location ADD COLUMN IF NOT EXISTS record_ts DATE NOT NULL DEFAULT CURRENT_DATE;
ALTER TABLE social_platform.hashtag ADD COLUMN IF NOT EXISTS record_ts DATE NOT NULL DEFAULT CURRENT_DATE;
ALTER TABLE social_platform.notification_type ADD COLUMN IF NOT EXISTS record_ts DATE NOT NULL DEFAULT CURRENT_DATE;
ALTER TABLE social_platform.post ADD COLUMN IF NOT EXISTS record_ts DATE NOT NULL DEFAULT CURRENT_DATE;
ALTER TABLE social_platform.post_hashtag ADD COLUMN IF NOT EXISTS record_ts DATE NOT NULL DEFAULT CURRENT_DATE;
ALTER TABLE social_platform.post_like ADD COLUMN IF NOT EXISTS record_ts DATE NOT NULL DEFAULT CURRENT_DATE;
ALTER TABLE social_platform.comment ADD COLUMN IF NOT EXISTS record_ts DATE NOT NULL DEFAULT CURRENT_DATE;
ALTER TABLE social_platform.post_media ADD COLUMN IF NOT EXISTS record_ts DATE NOT NULL DEFAULT CURRENT_DATE;
ALTER TABLE social_platform.story ADD COLUMN IF NOT EXISTS record_ts DATE NOT NULL DEFAULT CURRENT_DATE;
ALTER TABLE social_platform.follow ADD COLUMN IF NOT EXISTS record_ts DATE NOT NULL DEFAULT CURRENT_DATE;
ALTER TABLE social_platform.notification ADD COLUMN IF NOT EXISTS record_ts DATE NOT NULL DEFAULT CURRENT_DATE;
ALTER TABLE social_platform.post_view ADD COLUMN IF NOT EXISTS record_ts DATE NOT NULL DEFAULT CURRENT_DATE;
ALTER TABLE social_platform.story_view ADD COLUMN IF NOT EXISTS record_ts DATE NOT NULL DEFAULT CURRENT_DATE;
ALTER TABLE social_platform.conversation ADD COLUMN IF NOT EXISTS record_ts DATE NOT NULL DEFAULT CURRENT_DATE;
ALTER TABLE social_platform.conversation_participant ADD COLUMN IF NOT EXISTS record_ts DATE NOT NULL DEFAULT CURRENT_DATE;
ALTER TABLE social_platform.message ADD COLUMN IF NOT EXISTS record_ts DATE NOT NULL DEFAULT CURRENT_DATE;

COMMENT ON COLUMN social_platform."user".record_ts IS 'Record timestamp for audit tracking';

-- =====================================================
-- CREATE INDEXES FOR PERFORMANCE
-- =====================================================

CREATE INDEX IF NOT EXISTS idx_user_email ON social_platform."user"(email);
CREATE INDEX IF NOT EXISTS idx_user_username ON social_platform."user"(username);
CREATE INDEX IF NOT EXISTS idx_us_user ON social_platform.user_settings(user_id);
CREATE INDEX IF NOT EXISTS idx_us_setting ON social_platform.user_settings(settings_id);
CREATE INDEX IF NOT EXISTS idx_post_user ON social_platform.post(user_id);
CREATE INDEX IF NOT EXISTS idx_post_created ON social_platform.post(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_comment_post ON social_platform.comment(post_id);
CREATE INDEX IF NOT EXISTS idx_comment_user ON social_platform.comment(user_id);
CREATE INDEX IF NOT EXISTS idx_like_post ON social_platform.post_like(post_id);
CREATE INDEX IF NOT EXISTS idx_follow_follower ON social_platform.follow(follower_id);
CREATE INDEX IF NOT EXISTS idx_follow_following ON social_platform.follow(following_id);
CREATE INDEX IF NOT EXISTS idx_message_conversation ON social_platform.message(conversation_id);
CREATE INDEX IF NOT EXISTS idx_notification_user ON social_platform.notification(user_id);

-- =====================================================
-- VERIFICATION QUERIES
-- =====================================================

-- Verify row counts
SELECT 'user' AS table_name, COUNT(*) AS row_count FROM social_platform."user"
UNION ALL SELECT 'settings', COUNT(*) FROM social_platform.settings
UNION ALL SELECT 'user_settings', COUNT(*) FROM social_platform.user_settings
UNION ALL SELECT 'post', COUNT(*) FROM social_platform.post
UNION ALL SELECT 'comment', COUNT(*) FROM social_platform.comment
UNION ALL SELECT 'post_like', COUNT(*) FROM social_platform.post_like
UNION ALL SELECT 'follow', COUNT(*) FROM social_platform.follow
UNION ALL SELECT 'conversation', COUNT(*) FROM social_platform.conversation
UNION ALL SELECT 'message', COUNT(*) FROM social_platform.message;

-- Verify record_ts is populated
SELECT 'Verifing that record_ts is populated' AS verification_status
WHERE NOT EXISTS (
    SELECT 1 FROM social_platform."user" WHERE record_ts IS NULL
    UNION ALL SELECT 1 FROM social_platform.post WHERE record_ts IS NULL
    UNION ALL SELECT 1 FROM social_platform.comment WHERE record_ts IS NULL
);
