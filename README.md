# goit-rdb-fp

Фінальний проєкт курсу. Робота з даними про інфекційні захворювання.

## Вміст

- `fp.sql` — SQL-код усіх 5 завдань (DDL + імпорт + нормалізація + запити + функція).
- `p1_*.png` … `p5_*.png` — скриншоти результатів.
- `notes.md` — короткі відповіді / пояснення до кроків.

## Порядок виконання

1. Відкрити `fp.sql` у Workbench, виконати секцію **Завдання 1**
   (`CREATE SCHEMA pandemic; USE pandemic;`).
2. Через **Table Data Import Wizard** імпортувати
   `infectious_cases.csv` у таблицю `infectious_cases`.
   Типи: `Year` → int; усе інше (Entity, Code, Number_*…) → text.
3. Виконати `SELECT COUNT(*) FROM infectious_cases;` → скриншот.
4. Виконати секцію **Завдання 2** (нормалізація до 3НФ):
   створюються `entities` і `cases`, заповнюються з `infectious_cases`.
5. Виконати запити **Завдання 3**, **4**, **5** — скриншоти результатів.

## Структура БД після нормалізації

```
entities (entity_id PK, entity, code, UNIQUE(entity, code))
       ▲
       │ FK entity_id
       │
cases (case_id PK, entity_id, year,
       number_yaws, polio_cases, cases_guinea_worm,
       number_rabies, number_malaria, number_hiv,
       number_tuberculosis, number_smallpox, number_cholera_cases)
```

Таблицю `infectious_cases` після нормалізації можна зберегти як
«сирий» джерело імпорту — вона не використовується у запитах з п.3–5.
