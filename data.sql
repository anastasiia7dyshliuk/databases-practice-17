-- Практична робота №17. Тестові дані (після schema.sql).
--   psql -h localhost -U anastasiia -d college -v ON_ERROR_STOP=1 -f data.sql
BEGIN;
TRUNCATE college.enrollments, college.course_materials, college.courses, college.teachers,
         college.students, college.departments RESTART IDENTITY;

INSERT INTO college.departments (code, name) VALUES
    ('IT',  'Інформаційні технології'),   -- 1
    ('FIZ', 'Фізика'),                    -- 2
    ('MAT', 'Математика'),                -- 3
    ('BIO', 'Біологія');                  -- 4: без курсів

INSERT INTO college.teachers (department_id, last_name, first_name, email, position) VALUES
    (1, 'Петренко',   'Іван',     'petrenko@college.edu',   'доцент'),     -- 1
    (1, 'Сидоренко',  'Ольга',    'sydorenko@college.edu',  'професор'),   -- 2
    (2, 'Гончар',     'Василь',   'honchar@college.edu',    'доцент'),     -- 3
    (3, 'Романенко',  'Наталія',  'romanenko@college.edu',  'професор'),   -- 4
    (3, 'Ковальчук',  'Петро',    'kovalchuk@college.edu',  'викладач'),   -- 5
    (4, 'Дмитренко',  'Алла',     'dmytrenko@college.edu',  'асистент');   -- 6: без курсів

-- Коди ENG і PROG повторюються в кількох підрозділах (для INTERSECT)
INSERT INTO college.courses (department_id, teacher_id, code, title, credits, tuition_fee) VALUES
    (1, 1,    'DB',   'Бази даних',               4, 1600.00),
    (1, 2,    'WEB',  'Вебтехнології',            3, 1200.00),
    (1, 1,    'OS',   'Операційні системи',       5, 2000.00),
    (1, 2,    'NET',  'Комп''ютерні мережі',      4, 1600.00),
    (1, 1,    'ENG',  'Англійська мова (ІТ)',     3, 1000.00),
    (1, 2,    'PROG', 'Програмування',            5, 1700.00),
    (2, 3,    'PHYS', 'Загальна фізика',          5, 1500.00),
    (2, 3,    'OPT',  'Оптика',                   3,  900.00),
    (2, NULL, 'ENG',  'Англійська мова (фізика)', 3, 1000.00),  -- викладача не призначено
    (2, 4,    'PROG', 'Програмування для фізиків',4, 1400.00),  -- веде викладачка математики
    (3, 4,    'CALC', 'Математичний аналіз',      6, 1800.00),
    (3, 5,    'STAT', 'Статистика',               4, 1200.00),  -- без реєстрацій
    (3, 5,    'ENG',  'Англійська мова (математика)', 3, 1000.00);  -- без реєстрацій

INSERT INTO college.students (last_name, first_name, group_code, email) VALUES
    ('Коваль',   'Олена',   'ІПЗ-41', 'koval@college.edu'),      -- 101
    ('Мельник',  'Андрій',  'ІПЗ-41', 'melnyk@college.edu'),     -- 102
    ('Шевченко', 'Ірина',   'ІПЗ-41', 'shevchenko@college.edu'), -- 103
    ('Бондар',   'Максим',  'ІПЗ-42', 'bondar@college.edu'),     -- 104
    ('Ткач',     'Марія',   'ІПЗ-42', 'tkach@college.edu'),      -- 105
    ('Лисенко',  'Олег',    'ІПЗ-42', 'lysenko@college.edu'),    -- 106: лише без оцінок
    ('Кравець',  'Софія',   'ФІЗ-21', 'kravets@college.edu'),    -- 107
    ('Олійник',  'Денис',   'ФІЗ-21', 'oliinyk@college.edu'),    -- 108
    ('Савчук',   'Юлія',    'МАТ-31', 'savchuk@college.edu'),    -- 109
    ('Гнатюк',   'Богдан',  'МАТ-31', 'hnatiuk@college.edu'),    -- 110
    ('Мороз',    'Тарас',   'МАТ-31', 'moroz@college.edu');      -- 111: без реєстрацій

-- Курс визначається парою (код підрозділу, код курсу); grade = NULL — курс ще не завершено
INSERT INTO college.enrollments (student_id, course_id, enrolled_on, grade, status)
SELECT v.student_id, c.course_id, DATE '2026-09-01', v.grade,
       CASE WHEN v.grade IS NULL THEN 'enrolled' ELSE 'completed' END
FROM (VALUES
    (101, 'IT', 'DB', 92), (102, 'IT', 'DB', 78), (103, 'IT', 'DB', 85),
    (104, 'IT', 'DB', 64), (105, 'IT', 'DB', NULL), (109, 'IT', 'DB', 71),
    (101, 'IT', 'WEB', 88), (102, 'IT', 'WEB', NULL), (104, 'IT', 'WEB', 95), (106, 'IT', 'WEB', NULL),
    (101, 'IT', 'OS', NULL), (103, 'IT', 'OS', 74), (105, 'IT', 'OS', 81),
    (106, 'IT', 'NET', NULL),
    (102, 'IT', 'ENG', 90), (104, 'IT', 'ENG', 70),
    (103, 'IT', 'PROG', 82), (105, 'IT', 'PROG', NULL),
    (107, 'FIZ', 'PHYS', 90), (108, 'FIZ', 'PHYS', 67), (101, 'FIZ', 'PHYS', NULL), (110, 'FIZ', 'PHYS', 83),
    (107, 'FIZ', 'OPT', NULL), (108, 'FIZ', 'OPT', 76),
    (107, 'FIZ', 'ENG', 85), (108, 'FIZ', 'ENG', 60),
    (107, 'FIZ', 'PROG', 88),
    (109, 'MAT', 'CALC', 97), (110, 'MAT', 'CALC', 88), (107, 'MAT', 'CALC', 61),
    (102, 'MAT', 'CALC', 70), (103, 'MAT', 'CALC', NULL)
) AS v(student_id, dept, code, grade)
JOIN college.departments d ON d.code = v.dept
JOIN college.courses c     ON c.department_id = d.department_id AND c.code = v.code;

COMMIT;
