# Week 1: Introduction to Databases and SQL Basics

## Learning Objectives
By the end of this week, you will:
- Understand what databases are and why they're important
- Know the difference between SQL and NoSQL databases
- Understand basic database concepts (tables, rows, columns)
- Write your first SQL queries
- Set up a development environment

## Learning Materials

### 📖 Reading Materials
1. **Database Fundamentals**
   - [What is a Database?](https://www.oracle.com/database/what-is-database/)
   - [RDBMS vs NoSQL](https://www.mongodb.com/nosql-explained/nosql-vs-sql)
   - [Database Design Basics](https://support.microsoft.com/en-us/office/database-design-basics-eb2159cf-1e30-401a-8084-bd4f9c9ca1f5)

2. **SQL Introduction**
   - [SQL Tutorial W3Schools](https://www.w3schools.com/sql/)
   - [Learn SQL in 20 minutes](https://www.youtube.com/watch?v=9ylj9NR0Lcg)

### 🎥 Video Resources
- [Database Design Course - Learn how to design and plan a database](https://www.youtube.com/watch?v=ztHopE5Wnpc)
- [SQL Tutorial - Full Database Course for Beginners](https://www.youtube.com/watch?v=HXV3zeQKqGY)

## Hands-on Exercises

### Exercise 1: Environment Setup
1. Install Docker Desktop
2. Pull and run PostgreSQL container:
   ```bash
   docker run --name postgres-db -e POSTGRES_PASSWORD=mypassword -p 5432:5432 -d postgres
   ```
3. Install DBeaver or your preferred SQL client
4. Connect to the database

### Exercise 2: First Database and Table
```sql
-- Create your first database
CREATE DATABASE learning_sql;

-- Create a simple table
CREATE TABLE students (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100),
    age INTEGER,
    email VARCHAR(100)
);

-- Insert some data
INSERT INTO students (name, age, email) VALUES 
('Alice Johnson', 20, 'alice@email.com'),
('Bob Smith', 22, 'bob@email.com'),
('Carol Davis', 21, 'carol@email.com');
```

### Exercise 3: Basic SELECT Queries
```sql
-- Select all students
SELECT * FROM students;

-- Select specific columns
SELECT name, email FROM students;

-- Select with conditions
SELECT * FROM students WHERE age > 20;

-- Count records
SELECT COUNT(*) FROM students;
```

## Weekly Project: Personal Library Database

Create a simple database to track books in a personal library:

1. **Design**: Create tables for books, authors, and genres
2. **Implementation**: Write SQL to create tables and insert sample data
3. **Queries**: Write queries to find books by author, genre, and publication year

**Starter Code**: See `project-starter.sql`

## Self-Assessment

### Quiz Questions
1. What is the difference between a database and a DBMS?
2. Name three advantages of using databases over file systems
3. What does CRUD stand for?
4. What is a primary key?
5. Write a SQL query to select all books published after 2020

### Reflection Questions
- What was the most challenging part of this week?
- How do you think databases are used in applications you use daily?
- What questions do you have about SQL so far?

## Next Week Preview
Week 2 will cover data types, table design, and more complex queries. Make sure you're comfortable with basic SELECT statements before moving on.

## Additional Resources
- [SQLBolt Interactive Tutorial](https://sqlbolt.com/)
- [PostgreSQL Documentation](https://www.postgresql.org/docs/)
- [Database Design Tool: draw.io](https://app.diagrams.net/)

## FAQ
**Q: Which SQL database should I start with?**
A: PostgreSQL is excellent for learning as it's standards-compliant and feature-rich.

**Q: Do I need to memorize all SQL commands?**
A: No! Focus on understanding concepts. You can always look up syntax.

**Q: How much time should I spend this week?**
A: Plan for 8-10 hours total: 4 hours reading/videos, 4-6 hours hands-on practice.