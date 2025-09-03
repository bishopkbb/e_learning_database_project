-- E-LEARNING SUBSCRIPTION PLATFORM DATABASE
-- Author: Tosin Ajibade
-- MySQL 8.0+
-- This script creates a relational schema with 1-1, 1-N, and N-N relationships.
-- Deliverables included: CREATE DATABASE, CREATE TABLE, and relationship constraints.


-- 1) CREATE DATABASE

CREATE DATABASE elearning_platform
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_0900_ai_ci;
USE elearning_platform;


-- 2) TABLES

-- 2.1 users: core identity table (student/instructor/admin via role)
CREATE TABLE users (
  id              BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  email           VARCHAR(191)    NOT NULL,
  password_hash   VARCHAR(255)    NOT NULL,
  full_name       VARCHAR(150)    NOT NULL,
  role            ENUM('student','instructor','admin') NOT NULL DEFAULT 'student',
  created_at      TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at      TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_users_email (email)
) ENGINE=InnoDB;

-- 1:1 extension of users for students
CREATE TABLE student_profiles (
  user_id       BIGINT UNSIGNED NOT NULL,
  phone         VARCHAR(30),
  date_of_birth DATE,
  country       VARCHAR(80),
  created_at    TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (user_id),
  CONSTRAINT fk_student_user
    FOREIGN KEY (user_id) REFERENCES users(id)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- 1:1 extension of users for instructors
CREATE TABLE instructor_profiles (
  user_id       BIGINT UNSIGNED NOT NULL,
  bio           TEXT,
  headline      VARCHAR(160),
  expertise     VARCHAR(255),
  created_at    TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (user_id),
  CONSTRAINT fk_instructor_user
    FOREIGN KEY (user_id) REFERENCES users(id)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- 2.2 course taxonomy
CREATE TABLE categories (
  id         BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name       VARCHAR(120)    NOT NULL,
  parent_id  BIGINT UNSIGNED NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uq_categories_name (name),
  CONSTRAINT fk_categories_parent
    FOREIGN KEY (parent_id) REFERENCES categories(id)
    ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE TABLE tags (
  id    BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name  VARCHAR(80)     NOT NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uq_tags_name (name)
) ENGINE=InnoDB;

-- 2.3 courses & lessons
CREATE TABLE courses (
  id             BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  instructor_id  BIGINT UNSIGNED NOT NULL,
  category_id    BIGINT UNSIGNED,
  title          VARCHAR(180)    NOT NULL,
  slug           VARCHAR(191)    NOT NULL,
  summary        TEXT,
  language       VARCHAR(20)     NOT NULL DEFAULT 'en',
  is_published   TINYINT(1)      NOT NULL DEFAULT 0,
  price_cents    INT UNSIGNED    NOT NULL DEFAULT 0,
  created_at     TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at     TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uq_courses_slug (slug),
  KEY idx_courses_instructor (instructor_id),
  KEY idx_courses_category (category_id),
  CONSTRAINT fk_courses_instructor
    FOREIGN KEY (instructor_id) REFERENCES users(id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_courses_category
    FOREIGN KEY (category_id) REFERENCES categories(id)
    ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT chk_course_price CHECK (price_cents >= 0)
) ENGINE=InnoDB;

CREATE TABLE lessons (
  id          BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  course_id   BIGINT UNSIGNED NOT NULL,
  title       VARCHAR(180)    NOT NULL,
  video_url   VARCHAR(255),
  position    INT UNSIGNED    NOT NULL,
  duration_s  INT UNSIGNED    NOT NULL DEFAULT 0,
  PRIMARY KEY (id),
  UNIQUE KEY uq_lessons_course_position (course_id, position),
  KEY idx_lessons_course (course_id),
  CONSTRAINT fk_lessons_course
    FOREIGN KEY (course_id) REFERENCES courses(id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT chk_lesson_position CHECK (position >= 1)
) ENGINE=InnoDB;

-- N:N courses <-> tags
CREATE TABLE course_tags (
  course_id BIGINT UNSIGNED NOT NULL,
  tag_id    BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (course_id, tag_id),
  KEY idx_course_tags_tag (tag_id),
  CONSTRAINT fk_course_tags_course
    FOREIGN KEY (course_id) REFERENCES courses(id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_course_tags_tag
    FOREIGN KEY (tag_id) REFERENCES tags(id)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- 2.4 enrollments (N:N students <-> courses) 
CREATE TABLE enrollments (
  id            BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  student_id    BIGINT UNSIGNED NOT NULL, -- references users.id with role=student
  course_id     BIGINT UNSIGNED NOT NULL,
  enrolled_at   TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,
  progress_pct  DECIMAL(5,2)    NOT NULL DEFAULT 0.00,
  PRIMARY KEY (id),
  UNIQUE KEY uq_enrollments_student_course (student_id, course_id),
  KEY idx_enrollments_course (course_id),
  CONSTRAINT fk_enrollments_student
    FOREIGN KEY (student_id) REFERENCES users(id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_enrollments_course
    FOREIGN KEY (course_id) REFERENCES courses(id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT chk_progress_pct CHECK (progress_pct >= 0.00 AND progress_pct <= 100.00)
) ENGINE=InnoDB;

-- 2.5 subscription plans and payments
CREATE TABLE plans (
  id                BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name              VARCHAR(80)     NOT NULL,
  price_cents       INT UNSIGNED    NOT NULL,
  billing_interval  ENUM('monthly','quarterly','yearly') NOT NULL,
  max_courses       INT UNSIGNED    NOT NULL DEFAULT 0, -- 0 = unlimited access
  PRIMARY KEY (id),
  UNIQUE KEY uq_plans_name (name),
  CONSTRAINT chk_price_nonneg CHECK (price_cents >= 0)
) ENGINE=InnoDB;

CREATE TABLE subscriptions (
  id             BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id        BIGINT UNSIGNED NOT NULL,
  plan_id        BIGINT UNSIGNED NOT NULL,
  status         ENUM('active','past_due','canceled','expired') NOT NULL DEFAULT 'active',
  start_date     DATE NOT NULL,
  end_date       DATE NOT NULL,
  created_at     TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_subscriptions_user (user_id),
  KEY idx_subscriptions_plan (plan_id),
  CONSTRAINT fk_subscriptions_user
    FOREIGN KEY (user_id) REFERENCES users(id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_subscriptions_plan
    FOREIGN KEY (plan_id) REFERENCES plans(id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT chk_dates_valid CHECK (end_date >= start_date)
) ENGINE=InnoDB;

CREATE TABLE payments (
  id               BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  subscription_id  BIGINT UNSIGNED NOT NULL,
  amount_cents     INT UNSIGNED    NOT NULL,
  currency         CHAR(3)         NOT NULL DEFAULT 'NGN',
  provider         ENUM('paystack','stripe','flutterwave','manual') NOT NULL,
  provider_ref     VARCHAR(191)    NOT NULL,
  status           ENUM('pending','successful','failed','refunded') NOT NULL,
  paid_at          TIMESTAMP NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uq_payments_provider_ref (provider, provider_ref),
  KEY idx_payments_subscription (subscription_id),
  CONSTRAINT fk_payments_subscription
    FOREIGN KEY (subscription_id) REFERENCES subscriptions(id)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- 2.6 audit log (optional but useful)
CREATE TABLE audit_logs (
  id           BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id      BIGINT UNSIGNED,
  action       VARCHAR(120) NOT NULL,
  details      JSON,
  created_at   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_audit_user (user_id),
  CONSTRAINT fk_audit_user
    FOREIGN KEY (user_id) REFERENCES users(id)
    ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB;


-- 3) SAMPLE RELATIONSHIP NOTES
-- - 1:1  users -> student_profiles (PK/FK user_id)
-- - 1:1  users -> instructor_profiles (PK/FK user_id)
-- - 1:N  users(instructor) -> courses
-- - 1:N  courses -> lessons
-- - N:N  courses <-> tags (via course_tags)
-- - N:N  users(student) <-> courses (via enrollments)
-- - 1:N  users -> subscriptions -> payments

