-- Практична робота №17. Повна схема college: схема з практичних №10–11 + таблиця teachers.
-- Зміни позначені «ПР17».
-- Дишлюк Анастасія, ІПЗ-41
-- Запуск:  psql -h localhost -U anastasiia -d college -v ON_ERROR_STOP=1 -f schema.sql
BEGIN;

DROP SCHEMA IF EXISTS college CASCADE;
CREATE SCHEMA college;

-- Доменна цілісність: оцінка 0..100 (NULL — оцінки ще немає)
CREATE DOMAIN college.grade_100 AS SMALLINT
    CONSTRAINT chk_grade_100 CHECK (VALUE BETWEEN 0 AND 100);

CREATE TABLE college.departments (
    department_id INTEGER GENERATED ALWAYS AS IDENTITY,
    code          VARCHAR(10) NOT NULL,
    name          TEXT        NOT NULL,
    CONSTRAINT pk_departments PRIMARY KEY (department_id),
    CONSTRAINT uq_departments_code UNIQUE (code),
    CONSTRAINT chk_departments_code CHECK (code ~ '^[A-Z]{2,10}$')
);

CREATE TABLE college.students (
    student_id INTEGER GENERATED ALWAYS AS IDENTITY (START WITH 101),
    last_name  VARCHAR(50)  NOT NULL,
    first_name VARCHAR(50)  NOT NULL,
    group_code VARCHAR(10)  NOT NULL,
    email      VARCHAR(254) NOT NULL,
    phone      VARCHAR(13),                       -- необов'язковий, але унікальний
    birth_date DATE,
    CONSTRAINT pk_students PRIMARY KEY (student_id),
    CONSTRAINT uq_students_email UNIQUE (email),
    CONSTRAINT uq_students_phone UNIQUE (phone),
    CONSTRAINT chk_students_email CHECK (email LIKE '_%@_%._%'),
    CONSTRAINT chk_students_phone CHECK (phone ~ '^\+380[0-9]{9}$'),
    CONSTRAINT chk_students_birth_date CHECK (birth_date BETWEEN DATE '1950-01-01' AND DATE '2015-12-31')
);

-- ПР17: викладачі; кожен належить до одного підрозділу
CREATE TABLE college.teachers (
    teacher_id    INTEGER GENERATED ALWAYS AS IDENTITY,
    department_id INTEGER      NOT NULL,
    last_name     VARCHAR(50)  NOT NULL,
    first_name    VARCHAR(50)  NOT NULL,
    email         VARCHAR(254) NOT NULL,
    position      VARCHAR(20)  NOT NULL DEFAULT 'викладач',
    CONSTRAINT pk_teachers PRIMARY KEY (teacher_id),
    CONSTRAINT uq_teachers_email UNIQUE (email),
    CONSTRAINT fk_teachers_department FOREIGN KEY (department_id)
        REFERENCES college.departments (department_id) ON DELETE RESTRICT,
    CONSTRAINT chk_teachers_email CHECK (email LIKE '_%@_%._%'),
    CONSTRAINT chk_teachers_position CHECK (position IN ('асистент', 'викладач', 'доцент', 'професор'))
);

CREATE TABLE college.courses (
    course_id     INTEGER GENERATED ALWAYS AS IDENTITY,
    department_id INTEGER       NOT NULL,
    teacher_id    INTEGER,                      -- ПР17: NULL — викладача ще не призначено
    code          VARCHAR(10)   NOT NULL,
    title         TEXT          NOT NULL,
    credits       SMALLINT      NOT NULL,
    tuition_fee   NUMERIC(10,2) NOT NULL DEFAULT 0,
    CONSTRAINT pk_courses PRIMARY KEY (course_id),
    -- ПР17: однакова дисципліна (код) може читатися в різних підрозділах
    CONSTRAINT uq_courses_department_code UNIQUE (department_id, code),
    -- підрозділ, що має курси, видалити не можна
    CONSTRAINT fk_courses_department FOREIGN KEY (department_id)
        REFERENCES college.departments (department_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_courses_teacher FOREIGN KEY (teacher_id)
        REFERENCES college.teachers (teacher_id) ON DELETE SET NULL,
    CONSTRAINT chk_courses_credits CHECK (credits BETWEEN 1 AND 30),
    CONSTRAINT chk_courses_fee CHECK (tuition_fee >= 0)
);

-- Матеріали курсу існують лише разом із курсом: видалення курсу видаляє матеріали
CREATE TABLE college.course_materials (
    material_id INTEGER GENERATED ALWAYS AS IDENTITY,
    course_id   INTEGER     NOT NULL,
    title       TEXT        NOT NULL,
    kind        VARCHAR(10) NOT NULL DEFAULT 'lecture',
    added_on    DATE        NOT NULL DEFAULT CURRENT_DATE,
    CONSTRAINT pk_course_materials PRIMARY KEY (material_id),
    CONSTRAINT uq_course_materials_title UNIQUE (course_id, title),
    CONSTRAINT fk_course_materials_course FOREIGN KEY (course_id)
        REFERENCES college.courses (course_id) ON DELETE CASCADE,
    CONSTRAINT chk_course_materials_kind CHECK (kind IN ('lecture', 'lab', 'test'))
);

CREATE TABLE college.enrollments (
    student_id  INTEGER     NOT NULL,
    course_id   INTEGER     NOT NULL,
    enrolled_on DATE        NOT NULL DEFAULT CURRENT_DATE,
    grade       college.grade_100,
    status      VARCHAR(10) NOT NULL DEFAULT 'enrolled',
    CONSTRAINT pk_enrollments PRIMARY KEY (student_id, course_id),
    CONSTRAINT fk_enrollments_student FOREIGN KEY (student_id)
        REFERENCES college.students (student_id) ON DELETE CASCADE,
    CONSTRAINT fk_enrollments_course FOREIGN KEY (course_id)
        REFERENCES college.courses (course_id) ON DELETE RESTRICT,
    CONSTRAINT chk_enrollments_status CHECK (status IN ('enrolled', 'completed', 'dropped')),
    CONSTRAINT chk_enrollments_completed CHECK (status <> 'completed' OR grade IS NOT NULL)
);

COMMIT;
