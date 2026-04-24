-- Фінальний проєкт. База даних pandemic
-- Автор: Більченко Іван

-- =============================================================
-- Завдання 1. Створення схеми + підготовка до імпорту CSV
-- =============================================================

DROP SCHEMA IF EXISTS `pandemic`;
CREATE SCHEMA `pandemic`
  DEFAULT CHARACTER SET utf8mb4
  COLLATE utf8mb4_0900_ai_ci;

USE `pandemic`;

-- Далі: через Table Data Import Wizard імпортувати
-- infectious_cases.csv у таблицю `infectious_cases`.
-- Типи колонок під час імпорту:
--   Entity, Code                        -> text
--   Year                                -> int
--   Number_yaws .. Number_cholera_cases -> text
--     (text, а не double, щоб зберегти порожні значення '')

-- Перевірка кількості завантажених рядків
SELECT COUNT(*) AS rows_loaded FROM `infectious_cases`;


-- =============================================================
-- Завдання 2. Нормалізація до 3НФ
-- Entity та Code повторюються для багатьох років —
-- виносимо їх у довідник `entities`, а замість них
-- у головній таблиці лишаємо FK entity_id.
-- =============================================================

-- 2.1 Довідник унікальних Entity/Code
DROP TABLE IF EXISTS `entities`;
CREATE TABLE `entities` (
    `entity_id` INT NOT NULL AUTO_INCREMENT,
    `entity`    VARCHAR(150) NOT NULL,
    `code`      VARCHAR(10)  NULL,
    PRIMARY KEY (`entity_id`),
    UNIQUE KEY `uq_entity_code` (`entity`, `code`)
) ENGINE = InnoDB;

INSERT INTO `entities` (`entity`, `code`)
SELECT DISTINCT
    TRIM(Entity),
    NULLIF(TRIM(Code), '')
FROM `infectious_cases`;

-- 2.2 Нормалізована таблиця фактів
DROP TABLE IF EXISTS `cases`;
CREATE TABLE `cases` (
    `case_id`              INT NOT NULL AUTO_INCREMENT,
    `entity_id`            INT NOT NULL,
    `year`                 INT NOT NULL,
    `number_yaws`          VARCHAR(30),
    `polio_cases`          VARCHAR(30),
    `cases_guinea_worm`    VARCHAR(30),
    `number_rabies`        VARCHAR(30),
    `number_malaria`       VARCHAR(30),
    `number_hiv`           VARCHAR(30),
    `number_tuberculosis`  VARCHAR(30),
    `number_smallpox`      VARCHAR(30),
    `number_cholera_cases` VARCHAR(30),
    PRIMARY KEY (`case_id`),
    CONSTRAINT `fk_cases_entity`
        FOREIGN KEY (`entity_id`) REFERENCES `entities` (`entity_id`)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    KEY `idx_cases_year` (`year`)
) ENGINE = InnoDB;

INSERT INTO `cases` (
    entity_id, year,
    number_yaws, polio_cases, cases_guinea_worm,
    number_rabies, number_malaria, number_hiv,
    number_tuberculosis, number_smallpox, number_cholera_cases
)
SELECT
    e.entity_id,
    ic.Year,
    ic.Number_yaws, ic.polio_cases, ic.cases_guinea_worm,
    ic.Number_rabies, ic.Number_malaria, ic.Number_hiv,
    ic.Number_tuberculosis, ic.Number_smallpox, ic.Number_cholera_cases
FROM `infectious_cases` AS ic
JOIN `entities` AS e
  ON e.entity = TRIM(ic.Entity)
 AND (
        e.code = NULLIF(TRIM(ic.Code), '')
        OR (e.code IS NULL AND (ic.Code IS NULL OR TRIM(ic.Code) = ''))
     );

-- Перевірки
SELECT
    (SELECT COUNT(*) FROM infectious_cases) AS total_raw,
    (SELECT COUNT(*) FROM entities)         AS total_entities,
    (SELECT COUNT(*) FROM cases)            AS total_cases;


-- =============================================================
-- Завдання 3. Аналіз Number_rabies
-- AVG / MIN / MAX / SUM по кожному (entity, code),
-- з фільтрацією порожніх значень, сорт AVG DESC, LIMIT 10.
-- =============================================================

SELECT
    e.entity,
    e.code,
    AVG(CAST(c.number_rabies AS DECIMAL(20,4))) AS avg_rabies,
    MIN(CAST(c.number_rabies AS DECIMAL(20,4))) AS min_rabies,
    MAX(CAST(c.number_rabies AS DECIMAL(20,4))) AS max_rabies,
    SUM(CAST(c.number_rabies AS DECIMAL(20,4))) AS sum_rabies
FROM `cases` AS c
JOIN `entities` AS e ON e.entity_id = c.entity_id
WHERE c.number_rabies IS NOT NULL
  AND TRIM(c.number_rabies) <> ''
GROUP BY e.entity, e.code
ORDER BY avg_rabies DESC
LIMIT 10;


-- =============================================================
-- Завдання 4. Дата з Year + поточна дата + різниця в роках
-- =============================================================

SELECT
    c.year,
    MAKEDATE(c.year, 1)                               AS year_start_date,
    CURDATE()                                         AS today,
    TIMESTAMPDIFF(YEAR, MAKEDATE(c.year, 1), CURDATE()) AS years_diff
FROM `cases` AS c
GROUP BY c.year
ORDER BY c.year;


-- =============================================================
-- Завдання 5. Власна функція різниці в роках
-- =============================================================

DROP FUNCTION IF EXISTS `years_from_year`;

DELIMITER //
CREATE FUNCTION `years_from_year`(in_year INT)
RETURNS INT
DETERMINISTIC
BEGIN
    RETURN TIMESTAMPDIFF(YEAR, MAKEDATE(in_year, 1), CURDATE());
END//
DELIMITER ;

-- Застосування функції
SELECT
    c.year,
    `years_from_year`(c.year) AS years_diff
FROM `cases` AS c
GROUP BY c.year
ORDER BY c.year;
