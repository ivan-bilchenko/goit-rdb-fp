-- Фінальний проєкт. База даних pandemic
-- Автор: Більченко Іван

-- =============================================================
-- Завдання 1. Створення схеми та імпорт CSV
-- =============================================================

DROP SCHEMA IF EXISTS `pandemic`;
CREATE SCHEMA `pandemic`
  DEFAULT CHARACTER SET utf8mb4
  COLLATE utf8mb4_0900_ai_ci;

USE `pandemic`;

-- Далі через Table Data Import Wizard імпортувати
-- infectious_cases.csv у таблицю `infectious_cases`.
-- Типи колонок під час імпорту:
--   Entity, Code                        -> text
--   Year                                -> int
--   Number_yaws .. Number_cholera_cases -> text

SELECT COUNT(*) AS rows_loaded FROM `infectious_cases`;


-- =============================================================
-- Завдання 2. Нормалізація до 3НФ
-- Entity та Code виносимо у довідник `entities`,
-- у головній таблиці `cases` — FK на нього.
-- =============================================================

-- 2.1 Довідник унікальних Entity/Code
DROP TABLE IF EXISTS `cases`;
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

-- 2.2 Нормалізована таблиця фактів з числовими колонками DECIMAL(22,12)
CREATE TABLE `cases` (
    `case_id`              INT NOT NULL AUTO_INCREMENT,
    `entity_id`            INT NOT NULL,
    `year`                 INT NOT NULL,
    `number_yaws`          DECIMAL(22,12) NULL,
    `polio_cases`          DECIMAL(22,12) NULL,
    `cases_guinea_worm`    DECIMAL(22,12) NULL,
    `number_rabies`        DECIMAL(22,12) NULL,
    `number_malaria`       DECIMAL(22,12) NULL,
    `number_hiv`           DECIMAL(22,12) NULL,
    `number_tuberculosis`  DECIMAL(22,12) NULL,
    `number_smallpox`      DECIMAL(22,12) NULL,
    `number_cholera_cases` DECIMAL(22,12) NULL,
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
    CAST(NULLIF(TRIM(ic.Number_yaws),          '') AS DECIMAL(22,12)),
    CAST(NULLIF(TRIM(ic.polio_cases),          '') AS DECIMAL(22,12)),
    CAST(NULLIF(TRIM(ic.cases_guinea_worm),    '') AS DECIMAL(22,12)),
    CAST(NULLIF(TRIM(ic.Number_rabies),        '') AS DECIMAL(22,12)),
    CAST(NULLIF(TRIM(ic.Number_malaria),       '') AS DECIMAL(22,12)),
    CAST(NULLIF(TRIM(ic.Number_hiv),           '') AS DECIMAL(22,12)),
    CAST(NULLIF(TRIM(ic.Number_tuberculosis),  '') AS DECIMAL(22,12)),
    CAST(NULLIF(TRIM(ic.Number_smallpox),      '') AS DECIMAL(22,12)),
    CAST(NULLIF(TRIM(ic.Number_cholera_cases), '') AS DECIMAL(22,12))
FROM `infectious_cases` AS ic
JOIN `entities` AS e
  ON e.entity = TRIM(ic.Entity)
 AND (
        e.code = NULLIF(TRIM(ic.Code), '')
        OR (e.code IS NULL AND (ic.Code IS NULL OR TRIM(ic.Code) = ''))
     );

SELECT
    (SELECT COUNT(*) FROM infectious_cases) AS total_raw,
    (SELECT COUNT(*) FROM entities)         AS total_entities,
    (SELECT COUNT(*) FROM cases)            AS total_cases;


-- =============================================================
-- Завдання 3. Аналіз Number_rabies
-- AVG / MIN / MAX / SUM по кожному (entity, code),
-- сорт AVG DESC, LIMIT 10.
-- =============================================================

SELECT
    e.entity,
    e.code,
    AVG(c.number_rabies) AS avg_rabies,
    MIN(c.number_rabies) AS min_rabies,
    MAX(c.number_rabies) AS max_rabies,
    SUM(c.number_rabies) AS sum_rabies
FROM `cases` AS c
JOIN `entities` AS e ON e.entity_id = c.entity_id
WHERE c.number_rabies IS NOT NULL
GROUP BY e.entity, e.code
ORDER BY avg_rabies DESC
LIMIT 10;


-- =============================================================
-- Завдання 4. Дата з Year, поточна дата, різниця в роках
-- =============================================================

SELECT
    c.year,
    MAKEDATE(c.year, 1)                                 AS year_start_date,
    CURDATE()                                           AS today,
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

SELECT
    c.year,
    `years_from_year`(c.year) AS years_diff
FROM `cases` AS c
GROUP BY c.year
ORDER BY c.year;
