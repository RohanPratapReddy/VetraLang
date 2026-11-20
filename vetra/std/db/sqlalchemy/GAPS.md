# db_sqlalchemy: status of the document sections

Rigorous tests still to write: golden SQL per dialect over a generated tree corpus, comparison with SQLAlchemy compiled output, precedence fuzz, DDL for every type and constraint on every dialect, circular foreign key sets.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 engine, pool, transactions | subset | engine description, pool counters, transaction state over db_core; no connection |
| 2 schema, types, constraints | subset | 13 types, primary key, unique, foreign key with ON DELETE, check, indexes, autoincrement, dependency order; no reflection, no sequences, no computed columns |
| 3 expression language | subset | operators, functions, IN, BETWEEN, CASE, CAST, EXISTS, subqueries, joins, CTE, set operations, window OVER (no frames) |
| 3 result cursors, `Row`, `Result` | blocked | need a connection |
| 4 declarative ORM, unit of work, Alembic | see db_orm | mapping and unit of work live in db_orm |
| 5B window frames, LATERAL, VALUES, RECURSIVE CTE, MERGE | blocked | not built |
| 5B DML | subset | INSERT rows or SELECT, upsert (ON CONFLICT, ON DUPLICATE KEY, INSERT IGNORE), UPDATE, DELETE, RETURNING or OUTPUT; no Oracle RETURNING INTO, no multi-table UPDATE |
| 7.1 error band | done | all 20 codes defined; produced: 8058, 8059, 8064, 8054, 8068 |
