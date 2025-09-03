#  E-Learning Subscription Platform Database

## Overview
This project implements a **relational database management system (RDBMS)** for an **E-Learning Subscription Platform** using **MySQL**.  

It is designed to support:
- User management (students, instructors, admins)
- Courses and lessons
- Subscriptions and payments
- Categories and tags for content organization
- Enrollment tracking
- Audit logging

The schema demonstrates **1:1, 1:N, and N:N relationships** with proper constraints and checks.

---

## 🎯 Use Case
The system models an **online learning platform** where:
- Instructors create courses and lessons.
- Students enroll in courses.
- Users subscribe to plans and make payments.
- Categories and tags classify courses.
- Audit logs track user actions.

---

## 📂 Database Schema
### Key Entities:
- **Users**
  - Core user table (students, instructors, admins distinguished by role).
- **Student Profiles** (1:1 with users).
- **Instructor Profiles** (1:1 with users).
- **Courses**
  - Linked to instructors and categories.
- **Lessons**
  - Belong to courses.
- **Categories & Tags**
  - Used for content classification.
- **Enrollments**
  - Students enrolled in courses (N:N).
- **Plans & Subscriptions**
  - Define billing and access limits.
- **Payments**
  - Linked to subscriptions.
- **Audit Logs**
  - Track user activities.

---

## 🔑 Relationships
- **1:1**
  - `users → student_profiles`
  - `users → instructor_profiles`
- **1:N**
  - `users(instructor) → courses`
  - `courses → lessons`
  - `subscriptions → payments`
- **N:N**
  - `courses ↔ tags` (via `course_tags`)
  - `users(student) ↔ courses` (via `enrollments`)

---

## 🛠️ Features
- **Data integrity** with `PRIMARY KEY`, `FOREIGN KEY`, `UNIQUE`, and `CHECK` constraints.
- **Referential actions** (`CASCADE`, `SET NULL`, `RESTRICT`) to maintain consistency.
- **ENUM types** for roles, statuses, and providers.
- **Timestamps** for auditing changes.

---

## 🚀 How to Use
1. Clone this repository or copy the `.sql` file.
2. Open MySQL and run:
   ```sql
   SOURCE elearning_platform.sql;
