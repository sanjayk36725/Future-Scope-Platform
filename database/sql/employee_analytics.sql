-- Future Scope Platform PostgreSQL student-course analytics
-- Practice script for PostgreSQL 14+; use a development database.
CREATE SCHEMA IF NOT EXISTS future_scope;
SET search_path TO future_scope, public;
CREATE TABLE IF NOT EXISTS students (
 student_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 full_name VARCHAR(100) NOT NULL,
 email VARCHAR(150) NOT NULL UNIQUE,
 department VARCHAR(80) NOT NULL,
 admission_year SMALLINT NOT NULL CHECK (admission_year BETWEEN 2000 AND 2100),
 created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE IF NOT EXISTS courses (
 course_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 course_name VARCHAR(120) NOT NULL UNIQUE,
 category VARCHAR(60) NOT NULL,
 fee NUMERIC(10,2) NOT NULL CHECK (fee >= 0)
);
CREATE TABLE IF NOT EXISTS enrollments (
 enrollment_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 student_id BIGINT NOT NULL REFERENCES students(student_id) ON DELETE CASCADE,
 course_id BIGINT NOT NULL REFERENCES courses(course_id) ON DELETE RESTRICT,
 enrolled_on DATE NOT NULL DEFAULT CURRENT_DATE,
 status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE',
 score NUMERIC(5,2) CHECK (score BETWEEN 0 AND 100),
 CONSTRAINT uq_student_course UNIQUE (student_id, course_id),
 CONSTRAINT ck_enrollment_status CHECK (status IN ('ACTIVE','COMPLETED','DROPPED'))
);
CREATE TABLE IF NOT EXISTS payments (
 payment_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 enrollment_id BIGINT NOT NULL REFERENCES enrollments(enrollment_id) ON DELETE CASCADE,
 amount NUMERIC(10,2) NOT NULL CHECK (amount > 0),
 paid_on DATE NOT NULL DEFAULT CURRENT_DATE,
 payment_status VARCHAR(20) NOT NULL DEFAULT 'PAID'
 CHECK (payment_status IN ('PAID','PENDING','REFUNDED'))
);
INSERT INTO students (full_name,email,department,admission_year) VALUES
('Aarav Kumar','aarav@example.com','Artificial Intelligence',2025),
('Diya Sharma','diya@example.com','Computer Science',2024),
('Kabir Raj','kabir@example.com','Information Technology',2025),
('Meera Nair','meera@example.com','Artificial Intelligence',2023)
ON CONFLICT (email) DO NOTHING;
INSERT INTO courses (course_name,category,fee) VALUES
('SQL for Analytics','Database',2500),
('Python Foundations','Programming',3000),
('Applied Machine Learning','Artificial Intelligence',4500)
ON CONFLICT (course_name) DO NOTHING;
INSERT INTO enrollments (student_id,course_id,status,score)
SELECT s.student_id,c.course_id,v.status,v.score
FROM (VALUES
 ('aarav@example.com','SQL for Analytics','COMPLETED',91.0),
 ('aarav@example.com','Python Foundations','ACTIVE',78.0),
 ('diya@example.com','SQL for Analytics','COMPLETED',86.0),
 ('kabir@example.com','Applied Machine Learning','ACTIVE',82.0),
 ('meera@example.com','Python Foundations','COMPLETED',95.0)
) AS v(email,course_name,status,score)
JOIN students s ON s.email=v.email
JOIN courses c ON c.course_name=v.course_name
ON CONFLICT (student_id,course_id) DO NOTHING;
INSERT INTO payments (enrollment_id,amount,payment_status)
SELECT e.enrollment_id,c.fee,'PAID'
FROM enrollments e JOIN courses c ON c.course_id=e.course_id
WHERE e.status <> 'DROPPED'
AND NOT EXISTS (SELECT 1 FROM payments p WHERE p.enrollment_id=e.enrollment_id);
SELECT student_id,full_name,department FROM students
WHERE admission_year >= 2024 ORDER BY full_name LIMIT 10;
SELECT s.full_name,c.course_name,e.status,e.score
FROM enrollments e JOIN students s ON s.student_id=e.student_id
JOIN courses c ON c.course_id=e.course_id ORDER BY s.full_name;
SELECT s.full_name,COUNT(e.enrollment_id) AS enrollment_count
FROM students s LEFT JOIN enrollments e ON e.student_id=s.student_id
GROUP BY s.student_id,s.full_name ORDER BY enrollment_count DESC;
SELECT c.course_name,COUNT(e.enrollment_id) AS learners,ROUND(AVG(e.score),2) AS avg_score
FROM courses c LEFT JOIN enrollments e ON e.course_id=c.course_id
GROUP BY c.course_id,c.course_name HAVING COUNT(e.enrollment_id)>0;
WITH revenue AS (
 SELECT c.course_name,SUM(p.amount) FILTER (WHERE p.payment_status='PAID') AS total_paid
 FROM courses c LEFT JOIN enrollments e ON e.course_id=c.course_id
 LEFT JOIN payments p ON p.enrollment_id=e.enrollment_id
 GROUP BY c.course_id,c.course_name
)
SELECT course_name,COALESCE(total_paid,0) AS revenue FROM revenue ORDER BY revenue DESC;
SELECT c.course_name,s.full_name,e.score,
 DENSE_RANK() OVER (PARTITION BY c.course_id ORDER BY e.score DESC) AS score_rank
FROM enrollments e JOIN students s ON s.student_id=e.student_id
JOIN courses c ON c.course_id=e.course_id WHERE e.score IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_students_department ON students(department);
CREATE INDEX IF NOT EXISTS idx_enrollments_student ON enrollments(student_id);
CREATE INDEX IF NOT EXISTS idx_enrollments_course_status ON enrollments(course_id,status);
CREATE INDEX IF NOT EXISTS idx_payments_paid_on ON payments(paid_on);
UPDATE enrollments SET status='COMPLETED'
WHERE enrollment_id=1 AND status='ACTIVE';
SELECT COUNT(*) AS student_count FROM students;
SELECT COUNT(*) AS course_count FROM courses;
EXPLAIN ANALYZE
SELECT s.full_name,c.course_name FROM enrollments e
JOIN students s ON s.student_id=e.student_id
JOIN courses c ON c.course_id=e.course_id WHERE e.status='COMPLETED';
-- CTEs, window functions, indexes, foreign keys, and query plans.
-- Review the result set and compare query execution plans.
