-- Week 4 Project: University Management System
-- Build a comprehensive university system with complex relationships

-- Task 1: Create the database structure
CREATE DATABASE university_system;

-- Departments table
CREATE TABLE departments (
    department_id SERIAL PRIMARY KEY,
    department_name VARCHAR(100) NOT NULL UNIQUE,
    department_code VARCHAR(10) NOT NULL UNIQUE,
    head_of_department_id INTEGER, -- Will reference professors
    budget DECIMAL(12,2),
    location VARCHAR(100),
    phone VARCHAR(20),
    email VARCHAR(100),
    established_date DATE,
    description TEXT
);

-- Professors table
CREATE TABLE professors (
    professor_id SERIAL PRIMARY KEY,
    employee_id VARCHAR(20) UNIQUE NOT NULL,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    phone VARCHAR(20),
    department_id INTEGER REFERENCES departments(department_id),
    hire_date DATE NOT NULL,
    salary DECIMAL(10,2),
    position VARCHAR(50) CHECK (position IN ('Assistant Professor', 'Associate Professor', 'Professor', 'Lecturer')),
    specialization VARCHAR(100),
    office_location VARCHAR(50),
    is_active BOOLEAN DEFAULT TRUE
);

-- Add foreign key constraint for department head
ALTER TABLE departments 
ADD CONSTRAINT fk_head_of_department 
FOREIGN KEY (head_of_department_id) REFERENCES professors(professor_id);

-- Students table
CREATE TABLE students (
    student_id SERIAL PRIMARY KEY,
    student_number VARCHAR(20) UNIQUE NOT NULL,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    phone VARCHAR(20),
    date_of_birth DATE,
    address TEXT,
    city VARCHAR(50),
    state VARCHAR(50),
    zip_code VARCHAR(10),
    admission_date DATE NOT NULL,
    major_department_id INTEGER REFERENCES departments(department_id),
    minor_department_id INTEGER REFERENCES departments(department_id),
    gpa DECIMAL(3,2) CHECK (gpa >= 0 AND gpa <= 4.0),
    credits_earned INTEGER DEFAULT 0,
    graduation_date DATE,
    status VARCHAR(20) DEFAULT 'Active' CHECK (status IN ('Active', 'Inactive', 'Graduated', 'Dropped')),
    advisor_id INTEGER REFERENCES professors(professor_id)
);

-- Courses table
CREATE TABLE courses (
    course_id SERIAL PRIMARY KEY,
    course_code VARCHAR(20) NOT NULL,
    course_name VARCHAR(100) NOT NULL,
    department_id INTEGER REFERENCES departments(department_id),
    credits INTEGER NOT NULL CHECK (credits > 0),
    course_level VARCHAR(20) CHECK (course_level IN ('Undergraduate', 'Graduate')),
    prerequisite_course_id INTEGER REFERENCES courses(course_id),
    description TEXT,
    syllabus TEXT,
    is_active BOOLEAN DEFAULT TRUE,
    UNIQUE(course_code, department_id)
);

-- Course sections table
CREATE TABLE course_sections (
    section_id SERIAL PRIMARY KEY,
    course_id INTEGER REFERENCES courses(course_id),
    professor_id INTEGER REFERENCES professors(professor_id),
    semester VARCHAR(20) NOT NULL,
    year INTEGER NOT NULL,
    section_number VARCHAR(10) NOT NULL,
    max_enrollment INTEGER DEFAULT 30,
    current_enrollment INTEGER DEFAULT 0,
    classroom VARCHAR(50),
    schedule_days VARCHAR(20), -- e.g., 'MWF', 'TTH'
    start_time TIME,
    end_time TIME,
    start_date DATE,
    end_date DATE,
    status VARCHAR(20) DEFAULT 'Open' CHECK (status IN ('Open', 'Closed', 'Cancelled')),
    UNIQUE(course_id, semester, year, section_number)
);

-- Enrollments table (Many-to-Many relationship)
CREATE TABLE enrollments (
    enrollment_id SERIAL PRIMARY KEY,
    student_id INTEGER REFERENCES students(student_id),
    section_id INTEGER REFERENCES course_sections(section_id),
    enrollment_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    grade VARCHAR(2) CHECK (grade IN ('A+', 'A', 'A-', 'B+', 'B', 'B-', 'C+', 'C', 'C-', 'D+', 'D', 'F', 'W', 'I')),
    grade_points DECIMAL(3,2),
    attendance_percentage DECIMAL(5,2),
    final_exam_score DECIMAL(5,2),
    midterm_score DECIMAL(5,2),
    assignment_score DECIMAL(5,2),
    status VARCHAR(20) DEFAULT 'Enrolled' CHECK (status IN ('Enrolled', 'Dropped', 'Completed', 'Withdrawn')),
    UNIQUE(student_id, section_id)
);

-- Research projects table
CREATE TABLE research_projects (
    project_id SERIAL PRIMARY KEY,
    project_title VARCHAR(200) NOT NULL,
    principal_investigator_id INTEGER REFERENCES professors(professor_id),
    department_id INTEGER REFERENCES departments(department_id),
    start_date DATE,
    end_date DATE,
    budget DECIMAL(12,2),
    funding_source VARCHAR(100),
    project_status VARCHAR(20) DEFAULT 'Active' CHECK (project_status IN ('Active', 'Completed', 'Cancelled', 'On Hold')),
    description TEXT
);

-- Student research participation (Many-to-Many)
CREATE TABLE student_research (
    participation_id SERIAL PRIMARY KEY,
    student_id INTEGER REFERENCES students(student_id),
    project_id INTEGER REFERENCES research_projects(project_id),
    role VARCHAR(50),
    start_date DATE,
    end_date DATE,
    hours_per_week INTEGER,
    stipend DECIMAL(8,2),
    UNIQUE(student_id, project_id)
);

-- Task 2: Insert sample data
-- Insert departments
INSERT INTO departments (department_name, department_code, budget, location, phone, email, established_date, description) VALUES
('Computer Science', 'CS', 2500000.00, 'Engineering Building', '+1-555-1001', 'cs@university.edu', '1975-09-01', 'Department of Computer Science and Engineering'),
('Mathematics', 'MATH', 1800000.00, 'Science Building', '+1-555-1002', 'math@university.edu', '1960-09-01', 'Department of Mathematics'),
('Physics', 'PHYS', 2200000.00, 'Physics Building', '+1-555-1003', 'physics@university.edu', '1955-09-01', 'Department of Physics'),
('Chemistry', 'CHEM', 2000000.00, 'Chemistry Building', '+1-555-1004', 'chem@university.edu', '1958-09-01', 'Department of Chemistry'),
('Biology', 'BIO', 1900000.00, 'Life Sciences Building', '+1-555-1005', 'bio@university.edu', '1962-09-01', 'Department of Biology');

-- Insert professors
INSERT INTO professors (employee_id, first_name, last_name, email, phone, department_id, hire_date, salary, position, specialization, office_location) VALUES
('EMP001', 'John', 'Anderson', 'j.anderson@university.edu', '+1-555-2001', 1, '2010-08-15', 95000.00, 'Professor', 'Database Systems', 'CS-201'),
('EMP002', 'Sarah', 'Johnson', 's.johnson@university.edu', '+1-555-2002', 1, '2015-01-20', 85000.00, 'Associate Professor', 'Machine Learning', 'CS-205'),
('EMP003', 'Michael', 'Brown', 'm.brown@university.edu', '+1-555-2003', 2, '2008-09-01', 90000.00, 'Professor', 'Abstract Algebra', 'MATH-101'),
('EMP004', 'Lisa', 'Davis', 'l.davis@university.edu', '+1-555-2004', 2, '2012-02-15', 78000.00, 'Associate Professor', 'Calculus', 'MATH-105'),
('EMP005', 'Robert', 'Wilson', 'r.wilson@university.edu', '+1-555-2005', 3, '2005-08-20', 98000.00, 'Professor', 'Quantum Physics', 'PHYS-301'),
('EMP006', 'Jennifer', 'Taylor', 'j.taylor@university.edu', '+1-555-2006', 4, '2011-01-10', 82000.00, 'Associate Professor', 'Organic Chemistry', 'CHEM-201'),
('EMP007', 'David', 'Martinez', 'd.martinez@university.edu', '+1-555-2007', 5, '2013-09-05', 79000.00, 'Assistant Professor', 'Molecular Biology', 'BIO-105'),
('EMP008', 'Amanda', 'Garcia', 'a.garcia@university.edu', '+1-555-2008', 1, '2018-08-25', 72000.00, 'Assistant Professor', 'Software Engineering', 'CS-210'),
('EMP009', 'Christopher', 'Lee', 'c.lee@university.edu', '+1-555-2009', 2, '2016-01-30', 75000.00, 'Assistant Professor', 'Statistics', 'MATH-110'),
('EMP010', 'Michelle', 'White', 'm.white@university.edu', '+1-555-2010', 3, '2014-09-15', 80000.00, 'Associate Professor', 'Thermodynamics', 'PHYS-205');

-- Update department heads
UPDATE departments SET head_of_department_id = 1 WHERE department_id = 1; -- CS
UPDATE departments SET head_of_department_id = 3 WHERE department_id = 2; -- MATH
UPDATE departments SET head_of_department_id = 5 WHERE department_id = 3; -- PHYS
UPDATE departments SET head_of_department_id = 6 WHERE department_id = 4; -- CHEM
UPDATE departments SET head_of_department_id = 7 WHERE department_id = 5; -- BIO

-- Insert students
INSERT INTO students (student_number, first_name, last_name, email, phone, date_of_birth, address, city, state, zip_code, admission_date, major_department_id, minor_department_id, gpa, credits_earned, advisor_id) VALUES
('STU001', 'Emily', 'Chen', 'e.chen@student.university.edu', '+1-555-3001', '2002-03-15', '123 Student Ave', 'University City', 'CA', '90210', '2020-08-25', 1, 2, 3.75, 90, 1),
('STU002', 'James', 'Rodriguez', 'j.rodriguez@student.university.edu', '+1-555-3002', '2001-07-22', '456 Dorm St', 'University City', 'CA', '90210', '2019-08-25', 1, NULL, 3.50, 105, 2),
('STU003', 'Sophia', 'Kim', 's.kim@student.university.edu', '+1-555-3003', '2002-11-08', '789 Campus Rd', 'University City', 'CA', '90210', '2020-08-25', 2, 1, 3.90, 85, 3),
('STU004', 'Alexander', 'Johnson', 'a.johnson@student.university.edu', '+1-555-3004', '2001-05-30', '321 University Blvd', 'University City', 'CA', '90210', '2019-08-25', 3, 2, 3.60, 100, 5),
('STU005', 'Isabella', 'Brown', 'i.brown@student.university.edu', '+1-555-3005', '2002-09-12', '654 College Way', 'University City', 'CA', '90210', '2020-08-25', 4, 5, 3.85, 88, 6),
('STU006', 'William', 'Davis', 'w.davis@student.university.edu', '+1-555-3006', '2003-01-18', '987 Academic Ave', 'University City', 'CA', '90210', '2021-08-25', 5, 4, 3.70, 60, 7),
('STU007', 'Olivia', 'Wilson', 'o.wilson@student.university.edu', '+1-555-3007', '2002-12-03', '147 Learning Lane', 'University City', 'CA', '90210', '2020-08-25', 1, 3, 3.95, 92, 8),
('STU008', 'Ethan', 'Garcia', 'e.garcia@student.university.edu', '+1-555-3008', '2001-04-17', '258 Education St', 'University City', 'CA', '90210', '2019-08-25', 2, NULL, 3.40, 110, 4),
('STU009', 'Ava', 'Martinez', 'a.martinez@student.university.edu', '+1-555-3009', '2002-08-25', '369 Knowledge Dr', 'University City', 'CA', '90210', '2020-08-25', 3, 1, 3.65, 95, 10),
('STU010', 'Noah', 'Taylor', 'n.taylor@student.university.edu', '+1-555-3010', '2003-06-07', '741 Wisdom Way', 'University City', 'CA', '90210', '2021-08-25', 4, 2, 3.80, 65, 6);

-- Insert courses
INSERT INTO courses (course_code, course_name, department_id, credits, course_level, prerequisite_course_id, description) VALUES
('CS101', 'Introduction to Computer Science', 1, 3, 'Undergraduate', NULL, 'Basic concepts of computer science and programming'),
('CS102', 'Data Structures', 1, 4, 'Undergraduate', 1, 'Fundamental data structures and algorithms'),
('CS201', 'Database Systems', 1, 3, 'Undergraduate', 2, 'Introduction to database design and SQL'),
('CS301', 'Advanced Algorithms', 1, 4, 'Undergraduate', 2, 'Advanced algorithmic techniques and analysis'),
('CS401', 'Machine Learning', 1, 3, 'Graduate', 3, 'Introduction to machine learning concepts'),
('MATH101', 'Calculus I', 2, 4, 'Undergraduate', NULL, 'Differential calculus'),
('MATH102', 'Calculus II', 2, 4, 'Undergraduate', 6, 'Integral calculus'),
('MATH201', 'Linear Algebra', 2, 3, 'Undergraduate', 6, 'Vector spaces and linear transformations'),
('MATH301', 'Abstract Algebra', 2, 4, 'Undergraduate', 8, 'Group theory and ring theory'),
('PHYS101', 'Physics I', 3, 4, 'Undergraduate', NULL, 'Classical mechanics'),
('PHYS102', 'Physics II', 3, 4, 'Undergraduate', 10, 'Electromagnetism and waves'),
('PHYS201', 'Modern Physics', 3, 3, 'Undergraduate', 11, 'Quantum mechanics and relativity'),
('CHEM101', 'General Chemistry', 4, 4, 'Undergraduate', NULL, 'Basic chemical principles'),
('CHEM201', 'Organic Chemistry', 4, 4, 'Undergraduate', 13, 'Structure and reactions of organic compounds'),
('BIO101', 'Biology I', 5, 4, 'Undergraduate', NULL, 'Cell biology and genetics'),
('BIO201', 'Molecular Biology', 5, 3, 'Undergraduate', 15, 'DNA, RNA, and protein synthesis');

-- Task 3: Practice Queries
-- Write queries to answer these questions using various JOIN types:

-- 1. List all students with their major department names
-- YOUR CODE HERE:


-- 2. Find all courses taught by professors in the Computer Science department
-- YOUR CODE HERE:


-- 3. List students who have the same advisor
-- YOUR CODE HERE:


-- 4. Find departments with no students majoring in them
-- YOUR CODE HERE:


-- 5. List all course prerequisites (course name and its prerequisite course name)
-- YOUR CODE HERE:


-- 6. Find professors who are department heads
-- YOUR CODE HERE:


-- 7. List students with both major and minor departments
-- YOUR CODE HERE:


-- 8. Find the average GPA by department
-- YOUR CODE HERE:


-- Advanced JOIN Queries:
-- 9. List all possible course combinations for cross-registration
-- YOUR CODE HERE:


-- 10. Find students who have higher GPA than their advisor's average advisee GPA
-- YOUR CODE HERE:


-- 11. List departments with their head's information and total budget
-- YOUR CODE HERE:


-- 12. Find courses that are prerequisites for multiple other courses
-- YOUR CODE HERE:


-- 13. List all professor-student pairs where the professor could potentially advise the student (same department)
-- YOUR CODE HERE:


-- 14. Find departments where all professors earn more than $80,000
-- YOUR CODE HERE:


-- 15. Create a hierarchical view of course prerequisites
-- YOUR CODE HERE:


-- Complex Relationship Queries:
-- 16. Find students who are majoring in one department but have an advisor from another department
-- YOUR CODE HERE:


-- 17. List all possible paths from introductory courses to advanced courses through prerequisites
-- YOUR CODE HERE:


-- 18. Find the degree of separation between any two professors (through shared students or departments)
-- YOUR CODE HERE:


-- 19. Create a complete academic family tree showing advisor-student relationships
-- YOUR CODE HERE:


-- 20. Find potential research collaborations based on complementary departments
-- YOUR CODE HERE: