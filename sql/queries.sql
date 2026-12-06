
-- 테스트용 값
SET @sid  = '20250B212';   -- 학번
SET @cid  = 22;            -- 수업번호
SET @prof = 1007;          -- 교수번호
SET @room = 'D0302';       -- 호실


-- 아이디, 비밀번호 확인
SELECT login_id, role
FROM Account
WHERE login_id = '20250B212'
  AND password_hash = SHA2('1234', 256);

-- 로그인한 사람 이름 가져오기
SELECT student_id, name FROM Student   WHERE login_id = '20250B212';
SELECT prof_num, name   FROM Professor WHERE login_id = 'p1007';
SELECT staff_num, name  FROM Staff     WHERE login_id = 'staff01';


-- 1-1. 수업 목록
SELECT c.course_id, s.subject_name, p.name AS prof_name,
       r.building, r.room_id, r.room_name,
       CONCAT(c.grade, '-', c.class_no) AS target,
       GROUP_CONCAT(CONCAT(t.day, ' ', t.begin_time, '~', t.end_time, '교시')
                    ORDER BY FIELD(t.day, '월','화','수','목','금','토') SEPARATOR ', ') AS times,
       IF(rg.student_id IS NULL, '', '신청함') AS status
FROM Course c
JOIN Subject s     ON s.subject_id = c.subject_id
JOIN Professor p   ON p.prof_num = c.prof_num
JOIN Classroom r   ON r.room_id = c.room_id
JOIN class_time t  ON t.course_id = c.course_id
LEFT JOIN Registration rg ON rg.course_id = c.course_id AND rg.student_id = @sid
WHERE c.dept_id = 1
  AND c.grade = 2
  AND s.subject_name LIKE CONCAT('%', '', '%')
GROUP BY c.course_id, s.subject_name, p.name, r.building, r.room_id, r.room_name,
         c.grade, c.class_no, rg.student_id
ORDER BY s.subject_name, target;


-- 1-2. 신청 전 검사 ① 이미 신청한 수업인지
SELECT COUNT(*) AS cnt
FROM Registration
WHERE student_id = @sid AND course_id = @cid;

-- 1-3. 신청 전 검사 ② 같은 과목의 다른 분반을 신청했는지
SELECT s.subject_name
FROM Registration rg
JOIN Subject s ON s.subject_id = rg.subject_id
WHERE rg.student_id = @sid
  AND rg.subject_id = (SELECT subject_id FROM Course WHERE course_id = @cid);

-- 1-4. 신청 전 검사 ③ 내가 신청한 수업과 시간이 겹치는지
SELECT DISTINCT s.subject_name, b.day, b.begin_time, b.end_time
FROM class_time a
JOIN Period a1 ON a1.period_type = a.period_type AND a1.period_no = a.begin_time
JOIN Period a2 ON a2.period_type = a.period_type AND a2.period_no = a.end_time
JOIN class_time b ON b.day = a.day
JOIN Period b1 ON b1.period_type = b.period_type AND b1.period_no = b.begin_time
JOIN Period b2 ON b2.period_type = b.period_type AND b2.period_no = b.end_time
JOIN Registration rg ON rg.course_id = b.course_id AND rg.student_id = @sid
JOIN Course c  ON c.course_id = b.course_id
JOIN Subject s ON s.subject_id = c.subject_id
WHERE a.course_id = @cid
  AND a1.start_time < b2.end_time
  AND b1.start_time < a2.end_time;

-- 1-5. 수강신청
INSERT INTO Registration (student_id, course_id, subject_id)
SELECT @sid, course_id, subject_id
FROM Course
WHERE course_id = @cid;

-- 1-6. 수강 취소
-- DELETE FROM Registration WHERE student_id = @sid AND course_id = @cid;

-- 1-7. 수강 정정
-- START TRANSACTION;
-- DELETE FROM Registration WHERE student_id = @sid AND course_id = @old_cid;
-- INSERT INTO Registration (student_id, course_id, subject_id)
--     SELECT @sid, course_id, subject_id FROM Course WHERE course_id = @new_cid;
-- COMMIT;   

-- 1-8. 신청한 과목 조회
SELECT c.course_id, s.subject_name, p.name AS prof_name,
       r.building, r.room_id, r.room_name,
       t.day, t.period_type, t.begin_time, t.end_time,
       p1.start_time, p2.end_time AS finish_time
FROM Registration rg
JOIN Course c     ON c.course_id = rg.course_id
JOIN Subject s    ON s.subject_id = c.subject_id
JOIN Professor p  ON p.prof_num = c.prof_num
JOIN Classroom r  ON r.room_id = c.room_id
JOIN class_time t ON t.course_id = c.course_id
JOIN Period p1    ON p1.period_type = t.period_type AND p1.period_no = t.begin_time
JOIN Period p2    ON p2.period_type = t.period_type AND p2.period_no = t.end_time
WHERE rg.student_id = @sid
ORDER BY FIELD(t.day, '월','화','수','목','금','토'), p1.start_time;


--2. 교수


-- 2-1. 담당 교과목 + 건물, 강의실, 수강 인원
SELECT c.course_id, s.subject_name,
       d.dept_name, CONCAT(c.grade, '-', c.class_no) AS target,
       r.building, r.room_id, r.room_name,
       (SELECT COUNT(*) FROM Registration rg WHERE rg.course_id = c.course_id) AS student_cnt
FROM Course c
JOIN Subject s    ON s.subject_id = c.subject_id
JOIN Department d ON d.dept_id = c.dept_id
JOIN Classroom r  ON r.room_id = c.room_id
WHERE c.prof_num = @prof
ORDER BY s.subject_name;

-- 2-2. 과목 선택 → 건물, 강의실, 교수 정보
SELECT c.course_id, s.subject_name, p.name AS prof_name,
       r.building, r.room_id, r.room_name
FROM Course c
JOIN Subject s   ON s.subject_id = c.subject_id
JOIN Professor p ON p.prof_num = c.prof_num
JOIN Classroom r ON r.room_id = c.room_id
WHERE c.course_id = @cid;

-- 2-3. 과목 선택 → 신청 학생 명단
SELECT st.student_id, st.name, d.dept_name, st.grade, st.class_no
FROM Registration rg
JOIN Student st   ON st.student_id = rg.student_id
JOIN Department d ON d.dept_id = st.dept_id
WHERE rg.course_id = @cid
ORDER BY st.student_id;

-- 2-4. 건물 목록 / 건물 선택
SELECT DISTINCT building FROM Classroom ORDER BY building;

SELECT r.room_id, r.room_name, c.course_id, s.subject_name, p.name AS prof_name
FROM Course c
JOIN Classroom r ON r.room_id = c.room_id
JOIN Subject s   ON s.subject_id = c.subject_id
JOIN Professor p ON p.prof_num = c.prof_num
WHERE r.building = '정보통신관'
ORDER BY r.room_id, s.subject_name;

-- 2-5. 강의실 선택
SELECT c.course_id, s.subject_name, p.name AS prof_name,
       t.day, t.period_type, t.begin_time, t.end_time
FROM Course c
JOIN Subject s    ON s.subject_id = c.subject_id
JOIN Professor p  ON p.prof_num = c.prof_num
JOIN class_time t ON t.course_id = c.course_id
WHERE c.room_id = @room
ORDER BY FIELD(t.day, '월','화','수','목','금','토'), t.begin_time;


-- -----------------------------------------
-- 3. 교무처 직원 - 교과목 추가 / 수정 / 삭제
-- -----------------------------------------

-- 3-1. 교과목 추가
-- START TRANSACTION;
-- INSERT INTO Course (subject_id, dept_id, grade, class_no, prof_num, room_id)
--     VALUES (@subject, @dept, @grade, @class_no, @prof, @room);
-- SET @new_cid = LAST_INSERT_ID();
-- INSERT INTO class_time (course_id, day, period_type, begin_time, end_time)
--     VALUES (@new_cid, '금', '주간', 6, 8);
-- COMMIT;

-- 새 과목이면 과목부터 추가
-- INSERT INTO Subject (subject_name) VALUES ('새 과목명');

-- 3-2. 교과목 수정
-- UPDATE Course SET room_id = @room, prof_num = @prof WHERE course_id = @cid;

-- 3-3. 교과목 삭제

-- DELETE FROM Course WHERE course_id = @cid;

-- 삭제 전에 신청 학생 수 확인해서 안내 문구 띄우기
SELECT COUNT(*) AS cnt FROM Registration WHERE course_id = @cid;

-- 3-4. 충돌 검사: 같은 강의실에서 시간이 겹치는 수업
SELECT c1.room_id, t1.day,
       c1.course_id AS course1, s1.subject_name AS subject1,
       c2.course_id AS course2, s2.subject_name AS subject2
FROM Course c1
JOIN Course c2     ON c2.room_id = c1.room_id AND c1.course_id < c2.course_id
JOIN class_time t1 ON t1.course_id = c1.course_id
JOIN class_time t2 ON t2.course_id = c2.course_id AND t2.day = t1.day
JOIN Period a1 ON a1.period_type = t1.period_type AND a1.period_no = t1.begin_time
JOIN Period a2 ON a2.period_type = t1.period_type AND a2.period_no = t1.end_time
JOIN Period b1 ON b1.period_type = t2.period_type AND b1.period_no = t2.begin_time
JOIN Period b2 ON b2.period_type = t2.period_type AND b2.period_no = t2.end_time
JOIN Subject s1 ON s1.subject_id = c1.subject_id
JOIN Subject s2 ON s2.subject_id = c2.subject_id
WHERE a1.start_time < b2.end_time
  AND b1.start_time < a2.end_time;


-- -----------------------------------------
-- 4. 기본 테이블 관리 (삽입 / 수정 / 삭제)
-- -----------------------------------------

-- 학과
-- INSERT INTO Department (dept_id, dept_name) VALUES (6, '새학과');
-- UPDATE Department SET dept_name = '바뀐이름' WHERE dept_id = 6;
-- DELETE FROM Department WHERE dept_id = 6;     

-- 반
-- INSERT INTO ClassGroup (dept_id, grade, class_no) VALUES (1, 2, 3);
-- DELETE FROM ClassGroup WHERE dept_id = 1 AND grade = 2 AND class_no = 3;

-- 강의실
-- INSERT INTO Classroom (room_id, building, room_name) VALUES ('D0501', '정보통신관', '새실습실');
-- UPDATE Classroom SET room_name = '바뀐이름' WHERE room_id = 'D0501';
-- DELETE FROM Classroom WHERE room_id = 'D0501';

-- 과목
-- UPDATE Subject SET subject_name = '바뀐과목명' WHERE subject_id = @subject;
-- DELETE FROM Subject WHERE subject_id = @subject;   -- 수업이 있으면 안 지워짐

-- 교수
-- INSERT INTO Account (login_id, password_hash, role) VALUES ('p1013', SHA2('1234', 256), 'professor');
-- INSERT INTO Professor (prof_num, name, dept_id, login_id) VALUES (1013, '새교수', 1, 'p1013');
-- UPDATE Professor SET dept_id = 1 WHERE prof_num = 1013;
-- DELETE FROM Professor WHERE prof_num = 1013;       -- 담당 수업이 있으면 RESTRICT

-- 학생
-- INSERT INTO Account (login_id, password_hash, role) VALUES ('20250B999', SHA2('1234', 256), 'student');
-- INSERT INTO Student (student_id, name, dept_id, grade, class_no, login_id)
--     VALUES ('20250B999', '새학생', 1, 2, 1, '20250B999');
-- UPDATE Student SET grade = 3 WHERE student_id = '20250B999';
-- DELETE FROM Student WHERE student_id = '20250B999';  -- 수강 기록은 CASCADE로 같이 삭제
