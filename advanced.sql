-- Практична робота №17. Складні багатотабличні запити (JOIN + підзапити)
-- Дишлюк Анастасія, ІПЗ-41
--   psql -h localhost -U anastasiia -d college -f advanced.sql
-- Перед запуском: schema.sql, data.sql.
\pset null '∅'
SET search_path = college;

\echo '=== 1. Підрозділ → кількість курсів → кількість реєстрацій (запит із завдання) ==='
-- Після другого JOIN кожен курс повторюється стільки разів, скільки має реєстрацій,
-- тому курси рахуються через COUNT(DISTINCT). Реєстрації рахуються за e.student_id:
-- для курсу без реєстрацій там NULL, і COUNT його не враховує.
SELECT d.name AS department,
       COUNT(DISTINCT c.course_id) AS courses,
       COUNT(e.student_id) AS enrollments
FROM college.departments AS d
LEFT JOIN college.courses AS c USING (department_id)
LEFT JOIN college.enrollments AS e USING (course_id)
GROUP BY d.name
ORDER BY enrollments DESC;

\echo '--- 1a. Що дають COUNT без DISTINCT і COUNT(*) ---'
-- COUNT(c.course_id) рахує рядки після множення, а не курси; COUNT(*) рахує й рядок Біології з NULL.
SELECT d.name AS department,
       COUNT(DISTINCT c.course_id) AS courses,
       COUNT(c.course_id)          AS course_rows,
       COUNT(*)                    AS all_rows,
       COUNT(e.student_id)         AS enrollments
FROM departments AS d
LEFT JOIN courses AS c USING (department_id)
LEFT JOIN enrollments AS e USING (course_id)
GROUP BY d.department_id, d.name
ORDER BY d.department_id;

\echo '--- 1b. Перевірка: ті самі числа незалежними скалярними підзапитами ---'
-- Порожній результат EXCEPT означає, що звіт із JOIN збігається з незалежним обчисленням.
(SELECT d.name,
        COUNT(DISTINCT c.course_id),
        COUNT(e.student_id)
 FROM departments AS d
 LEFT JOIN courses AS c USING (department_id)
 LEFT JOIN enrollments AS e USING (course_id)
 GROUP BY d.department_id, d.name)
EXCEPT
(SELECT d.name,
        (SELECT count(*) FROM courses c WHERE c.department_id = d.department_id),
        (SELECT count(*) FROM enrollments e JOIN courses c USING (course_id)
         WHERE c.department_id = d.department_id)
 FROM departments AS d);

\echo '--- 1c. Той самий звіт з INNER JOIN ---'
-- Біологія (без курсів) зникає; у Математики лишається 1 курс, бо STAT і ENG без реєстрацій
-- відкидаються другим INNER JOIN. Кількість реєстрацій не змінюється.
SELECT d.name AS department,
       COUNT(DISTINCT c.course_id) AS courses,
       COUNT(e.student_id) AS enrollments
FROM departments AS d
JOIN courses AS c USING (department_id)
JOIN enrollments AS e USING (course_id)
GROUP BY d.name
ORDER BY enrollments DESC;

\echo '=== 2. Середній бал студента (лише студенти з хоча б однією оцінкою) ==='
-- COUNT(e.grade) і AVG(e.grade) не враховують NULL (курс ще не завершено).
-- WHERE не може відфільтрувати групу, тому умова на кількість оцінок стоїть у HAVING.
-- Лисенко (лише незавершені курси) відсіюється HAVING; Мороз (без реєстрацій) — ще INNER JOIN.
SELECT s.student_id,
       s.last_name || ' ' || s.first_name AS student,
       s.group_code,
       COUNT(e.course_id)     AS courses,
       COUNT(e.grade)         AS grades,
       ROUND(AVG(e.grade), 1) AS avg_grade
FROM students AS s
JOIN enrollments AS e ON e.student_id = s.student_id
GROUP BY s.student_id, s.last_name, s.first_name, s.group_code
HAVING COUNT(e.grade) >= 1
ORDER BY avg_grade DESC, s.student_id;

\echo '=== 3. Курси, які жодного разу не обрали ==='
-- а) LEFT JOIN + IS NULL: курси без пари в enrollments мають NULL у стовпцях e.
SELECT d.code AS dept, c.code, c.title
FROM courses AS c
JOIN departments AS d USING (department_id)
LEFT JOIN enrollments AS e ON e.course_id = c.course_id
WHERE e.course_id IS NULL
ORDER BY c.course_id;

-- б) NOT EXISTS: для кожного курсу перевіряється, що реєстрацій немає.
SELECT d.code AS dept, c.code, c.title
FROM courses AS c
JOIN departments AS d USING (department_id)
WHERE NOT EXISTS (SELECT 1 FROM enrollments AS e WHERE e.course_id = c.course_id)
ORDER BY c.course_id;

\echo '--- 3a. Порівняння: симетрична різниця результатів (0 рядків — однакові) ---'
(SELECT c.course_id FROM courses c LEFT JOIN enrollments e ON e.course_id = c.course_id
 WHERE e.course_id IS NULL
 EXCEPT
 SELECT c.course_id FROM courses c
 WHERE NOT EXISTS (SELECT 1 FROM enrollments e WHERE e.course_id = c.course_id))
UNION ALL
(SELECT c.course_id FROM courses c
 WHERE NOT EXISTS (SELECT 1 FROM enrollments e WHERE e.course_id = c.course_id)
 EXCEPT
 SELECT c.course_id FROM courses c LEFT JOIN enrollments e ON e.course_id = c.course_id
 WHERE e.course_id IS NULL);

\echo '--- 3b. Плани: обидва варіанти виконуються як Anti Join ---'
EXPLAIN (COSTS OFF)
SELECT c.course_id FROM courses c LEFT JOIN enrollments e ON e.course_id = c.course_id
WHERE e.course_id IS NULL;

EXPLAIN (COSTS OFF)
SELECT c.course_id FROM courses c
WHERE NOT EXISTS (SELECT 1 FROM enrollments e WHERE e.course_id = c.course_id);

\echo '--- 3c. Типова помилка LEFT JOIN: перевірка NULL у стовпці, який може бути NULL і при збігу ---'
-- e.grade IS NULL правдиве і для курсів без реєстрацій, і для реєстрацій без оцінки,
-- тому «не обраними» хибно стають курси, де хтось просто ще не отримав оцінку.
SELECT DISTINCT d.code AS dept, c.code
FROM courses AS c
JOIN departments AS d USING (department_id)
LEFT JOIN enrollments AS e ON e.course_id = c.course_id
WHERE e.grade IS NULL
ORDER BY 1, 2;

\echo '=== 4. Викладачі, які ведуть найбільше курсів ==='
-- Повне навантаження: LEFT JOIN, щоб викладачі без курсів теж були видні (0).
SELECT t.teacher_id, t.last_name || ' ' || t.first_name AS teacher,
       d.code AS dept, COUNT(c.course_id) AS courses
FROM teachers AS t
JOIN departments AS d ON d.department_id = t.department_id
LEFT JOIN courses AS c ON c.teacher_id = t.teacher_id
GROUP BY t.teacher_id, t.last_name, t.first_name, d.code
ORDER BY courses DESC, t.teacher_id;

\echo '--- 4a. Підзапит у HAVING: кількість курсів дорівнює максимальній ---'
-- Внутрішня похідна таблиця рахує курси кожного викладача, MAX бере найбільше значення.
SELECT t.last_name || ' ' || t.first_name AS teacher,
       COUNT(*) AS courses,
       string_agg(c.code, ', ' ORDER BY c.course_id) AS course_codes
FROM teachers AS t
JOIN courses AS c ON c.teacher_id = t.teacher_id
GROUP BY t.teacher_id, t.last_name, t.first_name
HAVING COUNT(*) = (SELECT MAX(per_teacher.cnt)
                   FROM (SELECT COUNT(*) AS cnt
                         FROM courses
                         WHERE teacher_id IS NOT NULL
                         GROUP BY teacher_id) AS per_teacher)
ORDER BY teacher;

\echo '--- 4b. Підзапит у FROM: похідна таблиця з рангом ---'
-- RANK() дає однакове місце однаковим значенням, тож обидва лідери мають rank = 1.
SELECT teacher, courses
FROM (SELECT t.last_name || ' ' || t.first_name AS teacher,
             COUNT(c.course_id) AS courses,
             RANK() OVER (ORDER BY COUNT(c.course_id) DESC) AS rnk
      FROM teachers AS t
      LEFT JOIN courses AS c ON c.teacher_id = t.teacher_id
      GROUP BY t.teacher_id, t.last_name, t.first_name) AS ranked
WHERE rnk = 1
ORDER BY teacher;

\echo '--- 4c. Чому не ORDER BY ... LIMIT 1: при рівній кількості втрачається другий лідер ---'
SELECT t.last_name, COUNT(*) AS courses
FROM teachers AS t
JOIN courses AS c ON c.teacher_id = t.teacher_id
GROUP BY t.teacher_id, t.last_name
ORDER BY courses DESC
LIMIT 1;

\echo '=== 5. Студенти з оцінкою, вищою за середню по курсу ==='
-- Корельований скалярний підзапит: для кожної реєстрації рахується середній бал саме її курсу
-- (e2.course_id = e.course_id). Реєстрації без оцінки відпадають: NULL > x не дає TRUE.
SELECT s.last_name || ' ' || s.first_name AS student,
       d.code || '/' || c.code AS course,
       e.grade,
       (SELECT ROUND(AVG(e2.grade), 1)
        FROM enrollments AS e2
        WHERE e2.course_id = e.course_id) AS course_avg
FROM enrollments AS e
JOIN students    AS s ON s.student_id    = e.student_id
JOIN courses     AS c ON c.course_id     = e.course_id
JOIN departments AS d ON d.department_id = c.department_id
WHERE e.grade > (SELECT AVG(e2.grade)
                 FROM enrollments AS e2
                 WHERE e2.course_id = e.course_id)
ORDER BY c.course_id, e.grade DESC;

\echo '--- 5a. Перевірка іншим способом: віконна функція AVG() OVER (PARTITION BY course_id) ---'
-- Порожній результат: множини пар (студент, курс) збігаються.
(SELECT e.student_id, e.course_id
 FROM enrollments AS e
 WHERE e.grade > (SELECT AVG(e2.grade) FROM enrollments e2 WHERE e2.course_id = e.course_id)
 EXCEPT
 SELECT student_id, course_id
 FROM (SELECT student_id, course_id, grade,
              AVG(grade) OVER (PARTITION BY course_id) AS course_avg
       FROM enrollments) AS w
 WHERE grade > course_avg)
UNION ALL
(SELECT student_id, course_id
 FROM (SELECT student_id, course_id, grade,
              AVG(grade) OVER (PARTITION BY course_id) AS course_avg
       FROM enrollments) AS w
 WHERE grade > course_avg
 EXCEPT
 SELECT e.student_id, e.course_id
 FROM enrollments AS e
 WHERE e.grade > (SELECT AVG(e2.grade) FROM enrollments e2 WHERE e2.course_id = e.course_id));

\echo '=== 6. INTERSECT: коди курсів, які є і в першого (IT), і в другого (FIZ) підрозділу ==='
SELECT code FROM courses WHERE department_id = 1
INTERSECT
SELECT code FROM courses WHERE department_id = 2
ORDER BY code;

\echo '--- 6a. Перетин усіх трьох підрозділів з курсами ---'
SELECT code FROM courses WHERE department_id = 1
INTERSECT
SELECT code FROM courses WHERE department_id = 2
INTERSECT
SELECT code FROM courses WHERE department_id = 3;

\echo '--- 6b. EXCEPT: коди, що є в IT, але немає у FIZ ---'
SELECT code FROM courses WHERE department_id = 1
EXCEPT
SELECT code FROM courses WHERE department_id = 2
ORDER BY code;

\echo '--- 6c. Перевірка INTERSECT самоз''єднанням (JOIN за кодом) ---'
-- Той самий набір кодів, а заразом видно назви курсів в обох підрозділах.
SELECT c1.code, c1.title AS it_title, c2.title AS fiz_title
FROM courses AS c1
JOIN courses AS c2 ON c2.code = c1.code
WHERE c1.department_id = 1 AND c2.department_id = 2
ORDER BY c1.code;
