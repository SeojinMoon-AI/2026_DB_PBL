
SET NAMES utf8mb4;

DROP TABLE IF EXISTS Registration;
DROP TABLE IF EXISTS class_time;
DROP TABLE IF EXISTS Course;
DROP TABLE IF EXISTS Period;
DROP TABLE IF EXISTS Subject;
DROP TABLE IF EXISTS Classroom;
DROP TABLE IF EXISTS Staff;
DROP TABLE IF EXISTS Professor;
DROP TABLE IF EXISTS Student;
DROP TABLE IF EXISTS Account;
DROP TABLE IF EXISTS ClassGroup;
DROP TABLE IF EXISTS Department;


-- 학과
CREATE TABLE Department (
    dept_id     INT          PRIMARY KEY,
    dept_name   VARCHAR(40)  NOT NULL UNIQUE
) DEFAULT CHARSET = utf8mb4;


-- 반
CREATE TABLE ClassGroup (
    dept_id     INT  NOT NULL,
    grade       INT  NOT NULL,
    class_no    INT  NOT NULL,
    PRIMARY KEY (dept_id, grade, class_no),
    FOREIGN KEY (dept_id) REFERENCES Department(dept_id),
    CHECK (grade BETWEEN 1 AND 4),
    CHECK (class_no >= 1)
) DEFAULT CHARSET = utf8mb4;


-- 로그인 계정
CREATE TABLE Account (
    login_id       VARCHAR(20)  PRIMARY KEY,
    password_hash  CHAR(64)     NOT NULL,
    role           VARCHAR(10)  NOT NULL,
    CHECK (role IN ('student', 'professor', 'staff'))
) DEFAULT CHARSET = utf8mb4;


-- 학생
CREATE TABLE Student (
    student_id  VARCHAR(10)  PRIMARY KEY,
    name        VARCHAR(40)  NOT NULL,
    dept_id     INT          NOT NULL,
    grade       INT          NOT NULL,
    class_no    INT          NOT NULL,
    login_id    VARCHAR(20)  NOT NULL UNIQUE,
    FOREIGN KEY (dept_id, grade, class_no) REFERENCES ClassGroup(dept_id, grade, class_no),
    FOREIGN KEY (login_id) REFERENCES Account(login_id)
) DEFAULT CHARSET = utf8mb4;


-- 교수
CREATE TABLE Professor (
    prof_num    INT          PRIMARY KEY,
    name        VARCHAR(40)  NOT NULL,
    dept_id     INT          NULL,
    login_id    VARCHAR(20)  NOT NULL UNIQUE,
    FOREIGN KEY (dept_id) REFERENCES Department(dept_id),
    FOREIGN KEY (login_id) REFERENCES Account(login_id)
) DEFAULT CHARSET = utf8mb4;


-- 교직원
CREATE TABLE Staff (
    staff_num   INT          PRIMARY KEY,
    name        VARCHAR(40)  NOT NULL,
    office      VARCHAR(40),
    login_id    VARCHAR(20)  NOT NULL UNIQUE,
    FOREIGN KEY (login_id) REFERENCES Account(login_id)
) DEFAULT CHARSET = utf8mb4;


-- 강의실
CREATE TABLE Classroom (
    room_id     VARCHAR(10)  PRIMARY KEY,      -- 예: D0401
    building    VARCHAR(40)  NOT NULL,
    room_name   VARCHAR(40)  NOT NULL
) DEFAULT CHARSET = utf8mb4;


-- 과목
CREATE TABLE Subject (
    subject_id    INT          AUTO_INCREMENT PRIMARY KEY,
    subject_name  VARCHAR(40)  NOT NULL UNIQUE
) DEFAULT CHARSET = utf8mb4;


-- 수업
CREATE TABLE Course (
    course_id   INT          AUTO_INCREMENT PRIMARY KEY,
    subject_id  INT          NOT NULL,
    dept_id     INT          NOT NULL,
    grade       INT          NOT NULL,
    class_no    INT          NOT NULL,
    prof_num    INT          NOT NULL,
    room_id     VARCHAR(10)  NOT NULL,
    UNIQUE (course_id, subject_id),            -- Registration의 복합 외래키가 참조
    FOREIGN KEY (subject_id) REFERENCES Subject(subject_id),
    FOREIGN KEY (dept_id, grade, class_no) REFERENCES ClassGroup(dept_id, grade, class_no),
    FOREIGN KEY (prof_num) REFERENCES Professor(prof_num) ON DELETE RESTRICT,
    FOREIGN KEY (room_id) REFERENCES Classroom(room_id) ON UPDATE CASCADE
) DEFAULT CHARSET = utf8mb4;


-- 교시표
CREATE TABLE Period (
    period_type  VARCHAR(10)  NOT NULL,
    period_no    INT          NOT NULL,
    start_time   TIME         NOT NULL,
    end_time     TIME         NOT NULL,
    PRIMARY KEY (period_type, period_no),
    CHECK (period_type IN ('주간', '야간')),
    CHECK (start_time < end_time)
) DEFAULT CHARSET = utf8mb4;


-- 수업시간
CREATE TABLE class_time (
    course_id    INT          NOT NULL,
    day          VARCHAR(3)   NOT NULL,
    period_type  VARCHAR(10)  NOT NULL,
    begin_time   INT          NOT NULL,
    end_time     INT          NOT NULL,
    PRIMARY KEY (course_id, day, period_type, begin_time),
    FOREIGN KEY (course_id) REFERENCES Course(course_id) ON DELETE CASCADE,
    FOREIGN KEY (period_type, begin_time) REFERENCES Period(period_type, period_no),
    FOREIGN KEY (period_type, end_time)   REFERENCES Period(period_type, period_no),
    CHECK (day IN ('월', '화', '수', '목', '금', '토')),
    CHECK (begin_time <= end_time)
) DEFAULT CHARSET = utf8mb4;


-- 수강신청
CREATE TABLE Registration (
    student_id  VARCHAR(10)  NOT NULL,
    course_id   INT          NOT NULL,
    subject_id  INT          NOT NULL,
    PRIMARY KEY (student_id, course_id),
    UNIQUE (student_id, subject_id),
    FOREIGN KEY (student_id) REFERENCES Student(student_id) ON DELETE CASCADE,
    FOREIGN KEY (course_id, subject_id) REFERENCES Course(course_id, subject_id) ON DELETE RESTRICT
) DEFAULT CHARSET = utf8mb4;
