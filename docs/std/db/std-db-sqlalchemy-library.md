# STANDARD SQLALCHEMY CORE & ORM LIBRARY ($std::sqlalchemy)

- **NOTE**: This specification defines **`$std::sqlalchemy`** (`std::sqlalchemy::core`, `std::sqlalchemy::orm`, `std::sqlalchemy::asyncio`, `std::alembic` — member `#114` of the [`std-db`](std-db-library.md) package in **`$default`**).
- **NOTE**: Mirrors Python's **SQLAlchemy 2.x** dual-layer architecture cleanly: a database-agnostic **SQL Expression Language (Core)** (`Engine`, `Connection`, `MetaData`, `Table`, `Column`, SQL types, `select`/`insert`/`update`/`delete`, `Result`/`Row`) paired with a **Unit-of-Work Declarative ORM** (`DeclarativeBase`, `Mapped[T]`, `mapped_column`, `relationship`, `Session`, `AsyncSession`, eager/lazy loader options, `hybrid_property`, `association_proxy`, and `Alembic` migration hooks), powered at runtime by [`database-engine.md`](../../engines/database-engine.md) (`BitsetUnitOfWork`, `JitVectorizedExecutor`, `ZeroCopyWireFramer`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

- **NOTE (round 2)**: execution classes, awaited-form signatures and the owned trait-object spelling follow [`std-db-library.md`](std-db-library.md) section 8.1 (gaps `R2-F4-02`, `R2-F4-01`; receiver notation `R2-A5-02`).

## Table of contents

1. Engine, pool, transactions; 2. Schema, types, reflection; 3. Core SQL expression language; 4. Declarative ORM, unit of work, Alembic; 5. Unit-of-work FSM and `$export`; 5B. Core extensions (windows, set ops, functions, DML/DDL forms, execution options, events); 5C. ORM mapping depth, inheritance, async session, Alembic operations; 6. worked example; 7. extended reference (7.1 `SqlAlchemyError`, 7.2 ownership, 7.3 edge cases, 7.4 performance, 7.5 migration, 7.6 tests, 7.7 links)

---

# 1. ENGINE, CONNECTION POOL & TRANSACTION LAYERS (`sqlalchemy::engine`)

```vetra
$enum: SaDialectKind    { PostgreSQL, MySQL, MariaDB, SQLite, Oracle, MSSQL }
$enum: SaPoolKind       { QueuePool, NullPool, StaticPool, AssertionPool, AsyncAdaptedQueuePool }
$enum: SaIsolationLevel { Autocommit, ReadUncommitted, ReadCommitted, RepeatableRead, Serializable }

$cls: "SaPool" {
    $mtd:"size"($self_ref) -> u32;
    $mtd:"checkedin"($self_ref) -> u32;
    $mtd:"checkedout"($self_ref) -> u32;
    $mtd:"overflow"($self_ref) -> i32;
    $mtd:"dispose"(&mut self) -> void;
}
$cls: "QueuePool"            { $field: SaPool base; }
$cls: "NullPool"             { $field: SaPool base; }
$cls: "StaticPool"           { $field: SaPool base; }
$cls: "AsyncAdaptedQueuePool"{ $field: SaPool base; }

$cls: "SaTransaction"         { $mtd:"commit"(&mut self) -> Result[void, DbError]; $mtd:"rollback"(&mut self) -> Result[void, DbError]; $mtd:"is_active"($self_ref) -> bool; }
$cls: "SaRootTransaction"     { $field: SaTransaction tx; }
$cls: "SaNestedTransaction"   { $field: SaTransaction tx; $field: str savepoint_name; }
$cls: "SaTwoPhaseTransaction" { $field: SaTransaction tx; $mtd:"prepare"(&mut self) -> Result[void, DbError]; }

$cls: "SaConnection" {
    $mtd:"execute"(&mut self, Any statement, Option[Any] parameters <- None) -> Result[SaCursorResult, DbError];
    $mtd:"scalar"(&mut self, Any statement, Option[Any] parameters <- None) -> Result[Option[Any], DbError];
    $mtd:"scalars"(&mut self, Any statement, Option[Any] parameters <- None) -> Result[SaScalarResult, DbError];
    $mtd:"begin"(&mut self) -> Result[SaRootTransaction, DbError];
    $mtd:"begin_nested"(&mut self) -> Result[SaNestedTransaction, DbError];
    $mtd:"begin_twophase"(&mut self, Option[str] xid <- None) -> Result[SaTwoPhaseTransaction, DbError];
    $mtd:"in_transaction"($self_ref) -> bool;
    $mtd:"execution_options"(&mut self, Option[SaIsolationLevel] isolation_level <- None, bool stream_results <- false) -> &mut SaConnection;
    $mtd:"commit"(&mut self) -> Result[void, DbError];
    $mtd:"rollback"(&mut self) -> Result[void, DbError];
    $mtd:"close"(&mut self) -> void;
}

$cls: "AsyncSaConnection" {
    $async $mtd:"execute"(&mut self, Any statement, Option[Any] parameters <- None) -> Result[SaCursorResult, DbError];
    $async $mtd:"scalar"(&mut self, Any statement, Option[Any] parameters <- None) -> Result[Option[Any], DbError];
    $async $mtd:"scalars"(&mut self, Any statement, Option[Any] parameters <- None) -> Result[SaScalarResult, DbError];
    $async $mtd:"begin"(&mut self) -> Result[SaRootTransaction, DbError];
    $async $mtd:"begin_nested"(&mut self) -> Result[SaNestedTransaction, DbError];
    $async $mtd:"run_sync"(&mut self, fn(&mut SaConnection) -> Any sync_fn) -> Result[Any, DbError];
    $async $mtd:"commit"(&mut self) -> Result[void, DbError];
    $async $mtd:"rollback"(&mut self) -> Result[void, DbError];
    $async $mtd:"close"(&mut self) -> void;
}

$cls: "SaEngine" {
    $field: SaDialectKind dialect;
    $field: SaPool pool;
    $mtd:"connect"(&mut self) -> Result[SaConnection, DbOperationalError];
    $mtd:"begin"(&mut self) -> Result[SaConnection, DbOperationalError];
    $mtd:"raw_connection"(&mut self) -> Result[$own dyn DbApiConnection, DbOperationalError];   # PENDING CONVENTION R2-F4-01 (owned trait object)
    $mtd:"dispose"(&mut self) -> void;
}

$cls: "AsyncSaEngine" {
    $field: SaDialectKind dialect;
    $mtd:"connect"(&mut self) -> Result[AsyncSaConnection, DbOperationalError];
    $mtd:"begin"(&mut self) -> Result[AsyncSaConnection, DbOperationalError];
    $async $mtd:"dispose"(&mut self) -> void;
}

$fn:"sa_create_engine"(str url, bool echo <- false, u32 pool_size <- 5u32, u32 max_overflow <- 10u32, f64 pool_timeout <- 30.0, bool pool_pre_ping <- true, SaPoolKind poolclass <- SaPoolKind::QueuePool) -> Result[SaEngine, DbError];
$fn:"sa_create_async_engine"(str url, bool echo <- false, u32 pool_size <- 5u32, u32 max_overflow <- 10u32, bool pool_pre_ping <- true) -> Result[AsyncSaEngine, DbError];
$fn:"sa_engine_from_config"(&$dict[str, str] configuration, str prefix <- "sqlalchemy.") -> Result[SaEngine, DbError];
```

---

# 2. SCHEMA, TYPES, CONSTRAINTS & REFLECTION (`sqlalchemy::schema`, `sqlalchemy::types`)

```vetra
$cls: "SaType"        { $field: str sql_name; $mtd:"compile"($self_ref, SaDialectKind dialect) -> str; }
$cls: "SaInteger"     { $field: SaType base; }
$cls: "SaBigInteger"  { $field: SaType base; }
$cls: "SaSmallInteger"{ $field: SaType base; }
$cls: "SaString"      { $static $method: "new"(Option[u32] length <- None) -> SaString; }
$cls: "SaText"        { $field: SaType base; }
$cls: "SaUnicode"     { $static $method: "new"(Option[u32] length <- None) -> SaUnicode; }
$cls: "SaFloat"       { $static $method: "new"(u8 precision <- 53u8) -> SaFloat; }
$cls: "SaNumeric"     { $static $method: "new"(u8 precision <- 10u8, u8 scale <- 2u8, bool asdecimal <- true) -> SaNumeric; }
$cls: "SaBoolean"     { $field: SaType base; }
$cls: "SaDate"        { $field: SaType base; }
$cls: "SaDateTime"    { $static $method: "new"(bool timezone <- false) -> SaDateTime; }
$cls: "SaTime"        { $static $method: "new"(bool timezone <- false) -> SaTime; }
$cls: "SaInterval"    { $field: SaType base; }
$cls: "SaLargeBinary" { $static $method: "new"(Option[u32] length <- None) -> SaLargeBinary; }
$cls: "SaJSON"        { $field: SaType base; }
$cls: "SaUUID"        { $static $method: "new"(bool as_uuid <- true) -> SaUUID; }
$cls: "SaEnum"        { $static $method: "new"(&$list[str] values, bool native_enum <- true) -> SaEnum; }
$cls: "SaARRAY"       { $static $method: "new"(SaType item_type, Option[u8] dimensions <- None) -> SaARRAY; }

$cls: "SaForeignKey"           { $static $method: "new"(str column_target, Option[str] ondelete <- None, Option[str] onupdate <- None) -> SaForeignKey; }
$cls: "SaColumn"               { $static $method: "new"(str name, SaType typ, bool primary_key <- false, bool nullable <- true, bool unique <- false, bool index <- false, Option[Any] default_val <- None) -> SaColumn; }
$cls: "SaPrimaryKeyConstraint" { $static $method: "new"(&$list[str] cols, Option[str] name <- None) -> SaPrimaryKeyConstraint; }
$cls: "SaForeignKeyConstraint" { $static $method: "new"(&$list[str] columns, &$list[str] refcolumns, Option[str] name <- None) -> SaForeignKeyConstraint; }
$cls: "SaUniqueConstraint"     { $static $method: "new"(&$list[str] cols, Option[str] name <- None) -> SaUniqueConstraint; }
$cls: "SaCheckConstraint"      { $static $method: "new"(str sqltext, Option[str] name <- None) -> SaCheckConstraint; }
$cls: "SaIndex"                { $static $method: "new"(str name, &$list[SaColumn] cols, bool unique <- false) -> SaIndex; }
$cls: "SaSequence"             { $static $method: "new"(str name, i64 start <- 1i64, i64 increment <- 1i64) -> SaSequence; }

$cls: "SaTable" {
    $field: str name;
    $field: Option[str] schema;
    $field: $dict[str, SaColumn] c;
    $static $method: "new"(str name, &mut SaMetaData metadata, &$list[SaColumn] columns) -> SaTable;
    $mtd:"insert"($self_ref) -> SaInsert;
    $mtd:"update"($self_ref) -> SaUpdate;
    $mtd:"delete"($self_ref) -> SaDelete;
    $mtd:"select"($self_ref) -> SaSelect;
    $mtd:"create"(&self, &mut SaEngine bind, bool checkfirst <- true) -> Result[void, DbError];
    $mtd:"drop"(&self, &mut SaEngine bind, bool checkfirst <- true) -> Result[void, DbError];
}

$cls: "SaMetaData" {
    $field: $dict[str, SaTable] tables;
    $static $method: "new"(Option[str] schema <- None) -> SaMetaData;
    $mtd:"create_all"(&self, &mut SaEngine bind, bool checkfirst <- true) -> Result[void, DbError];
    $mtd:"drop_all"(&self, &mut SaEngine bind, bool checkfirst <- true) -> Result[void, DbError];
    $mtd:"reflect"(&mut self, &mut SaEngine bind, Option[str] schema <- None, bool views <- false) -> Result[void, DbError];
}

$cls: "SaInspector" {
    $mtd:"get_table_names"(&self, Option[str] schema <- None) -> Result[$list[str], DbError];
    $mtd:"get_columns"(&self, str table_name, Option[str] schema <- None) -> Result[$list[$dict[str, Any]], DbError];
    $mtd:"get_pk_constraint"(&self, str table_name) -> Result[$dict[str, Any], DbError];
    $mtd:"get_foreign_keys"(&self, str table_name) -> Result[$list[$dict[str, Any]], DbError];
    $mtd:"get_indexes"(&self, str table_name) -> Result[$list[$dict[str, Any]], DbError];
    $mtd:"has_table"(&self, str table_name, Option[str] schema <- None) -> Result[bool, DbError];
}

$fn:"sa_inspect"(Any subject) -> Result[SaInspector, DbError];
```

---

# 3. CORE SQL EXPRESSION LANGUAGE & RESULT CURSORS (`sqlalchemy::sql`)

```vetra
$cls: "SaColumnElement" {
    $mtd:"label"($self_ref, str name) -> SaColumnElement;
    $mtd:"cast"($self_ref, SaType typ) -> SaColumnElement;
    $mtd:"asc"($self_ref) -> SaColumnElement;
    $mtd:"desc"($self_ref) -> SaColumnElement;
    $mtd:"in_"($self_ref, &$list[Any] values) -> SaColumnElement;
    $mtd:"is_"($self_ref, Option[Any] other) -> SaColumnElement;
    $mtd:"like"($self_ref, str pattern) -> SaColumnElement;
    $mtd:"ilike"($self_ref, str pattern) -> SaColumnElement;
    $mtd:"between"($self_ref, Any left, Any right) -> SaColumnElement;
}

$cls: "SaBindParam"  { $static $method: "new"(str key, Option[Any] value <- None, Option[SaType] typ <- None) -> SaBindParam; }
$cls: "SaTextClause" { $mtd:"bindparams"(&self, &$dict[str, Any] params) -> SaTextClause; $mtd:"columns"(&self, &$list[SaColumn] cols) -> SaTextClause; }
$cls: "SaCTE"        { $field: str name; $mtd:"alias"($self_ref, Option[str] name <- None) -> SaAlias; }
$cls: "SaSubquery"   { $field: $dict[str, SaColumnElement] c; $mtd:"alias"($self_ref, Option[str] name <- None) -> SaAlias; }
$cls: "SaAlias"      { $field: $dict[str, SaColumnElement] c; }
$cls: "SaJoin"       { $mtd:"select"($self_ref) -> SaSelect; }
$cls: "SaCase"       { $mtd:"otherwise"(&self, Any result) -> SaColumnElement; }

$cls: "SaSelect" {
    $mtd:"where"(&self, SaColumnElement criterion) -> SaSelect;
    $mtd:"select_from"(&self, Any from_obj) -> SaSelect;
    $mtd:"join"(&self, Any target, Option[SaColumnElement] onclause <- None, bool isouter <- false, bool full <- false) -> SaSelect;
    $mtd:"outerjoin"(&self, Any target, Option[SaColumnElement] onclause <- None) -> SaSelect;
    $mtd:"group_by"(&self, &$list[SaColumnElement] clauses) -> SaSelect;
    $mtd:"having"(&self, SaColumnElement criterion) -> SaSelect;
    $mtd:"order_by"(&self, &$list[SaColumnElement] clauses) -> SaSelect;
    $mtd:"distinct"(&self) -> SaSelect;
    $mtd:"limit"(&self, u64 limit) -> SaSelect;
    $mtd:"offset"(&self, u64 offset) -> SaSelect;
    $mtd:"cte"(&self, Option[str] name <- None, bool recursive <- false) -> SaCTE;
    $mtd:"subquery"(&self, Option[str] name <- None) -> SaSubquery;
    $mtd:"options"(&self, &$list[SaLoaderOption] opts) -> SaSelect;
    $mtd:"with_for_update"(&self, bool nowait <- false, bool skip_locked <- false, bool read <- false) -> SaSelect;
    $mtd:"compile"($self_ref, Option[SaDialectKind] dialect <- None) -> str;
    $mtd:"compile_checked"($self_ref, Option[SaDialectKind] dialect <- None) -> Result[str, SqlAlchemyError];   # ERR_SQL_ALCHEMY_COMPILE on unsupported constructs
}

$cls: "SaInsert" {
    $mtd:"values"(&self, &$dict[str, Any] vals) -> SaInsert;
    $mtd:"returning"(&self, &$list[SaColumnElement] cols) -> SaInsert;
    $mtd:"on_conflict_do_nothing"(&self, Option[&$list[str]] index_elements <- None) -> SaInsert;
    $mtd:"on_conflict_do_update"(&self, &$list[str] index_elements, &$dict[str, Any] set_) -> SaInsert;
}

$cls: "SaUpdate" {
    $mtd:"where"(&self, SaColumnElement criterion) -> SaUpdate;
    $mtd:"values"(&self, &$dict[str, Any] vals) -> SaUpdate;
    $mtd:"returning"(&self, &$list[SaColumnElement] cols) -> SaUpdate;
}

$cls: "SaDelete" {
    $mtd:"where"(&self, SaColumnElement criterion) -> SaDelete;
    $mtd:"returning"(&self, &$list[SaColumnElement] cols) -> SaDelete;
}

$cls: "SaRowMapping"   { $mtd:"get"($self_ref, str key) -> Option[Any]; $mtd:"keys"($self_ref) -> $list[str]; }
$cls: "SaRow"          { $field: SaRowMapping _mapping; $mtd:"tuple"($self_ref) -> $list[Any]; }
$cls: "SaScalarResult" { $mtd:"all"(&mut self) -> $list[Any]; $mtd:"first"(&mut self) -> Option[Any]; $mtd:"one"(&mut self) -> Result[Any, DbError]; $mtd:"one_or_none"(&mut self) -> Result[Option[Any], DbError]; $mtd:"unique"(&mut self) -> &mut SaScalarResult; }
$cls: "SaMappingResult"{ $mtd:"all"(&mut self) -> $list[SaRowMapping]; $mtd:"first"(&mut self) -> Option[SaRowMapping]; $mtd:"one"(&mut self) -> Result[SaRowMapping, DbError]; }

$cls: "SaResult" {
    $mtd:"all"(&mut self) -> $list[SaRow];
    $mtd:"first"(&mut self) -> Option[SaRow];
    $mtd:"one"(&mut self) -> Result[SaRow, DbError];
    $mtd:"one_or_none"(&mut self) -> Result[Option[SaRow], DbError];
    $mtd:"scalar"(&mut self) -> Option[Any];
    $mtd:"scalar_one"(&mut self) -> Result[Any, DbError];
    $mtd:"scalar_one_or_none"(&mut self) -> Result[Option[Any], DbError];
    $mtd:"scalars"(&mut self, u32 index <- 0u32) -> SaScalarResult;
    $mtd:"mappings"(&mut self) -> SaMappingResult;
    $mtd:"unique"(&mut self) -> &mut SaResult;
    $mtd:"partitions"(&mut self, Option[u32] size <- None) -> $list[$list[SaRow]];
    $mtd:"close"(&mut self) -> void;
}
$cls: "SaCursorResult" { $field: SaResult result; $field: i64 rowcount; $field: $list[Any] inserted_primary_key; }

$fn:"sa_select"(&$list[Any] entities) -> SaSelect;
$fn:"sa_insert"(Any table) -> SaInsert;
$fn:"sa_update"(Any table) -> SaUpdate;
$fn:"sa_delete"(Any table) -> SaDelete;
$fn:"sa_text"(str text) -> SaTextClause;
$fn:"sa_literal"(Any value, Option[SaType] type_ <- None) -> SaColumnElement;
$fn:"sa_literal_column"(str text) -> SaColumnElement;
$fn:"sa_column"(str text, Option[SaType] type_ <- None) -> SaColumnElement;
$fn:"sa_table"(str name, &$list[str] cols) -> SaTable;
$fn:"sa_func"(str fn_name, &$list[Any] args) -> SaColumnElement;
$fn:"sa_and"(&$list[SaColumnElement] clauses) -> SaColumnElement;
$fn:"sa_or"(&$list[SaColumnElement] clauses) -> SaColumnElement;
$fn:"sa_not"(SaColumnElement clause) -> SaColumnElement;
$fn:"sa_asc"(SaColumnElement col) -> SaColumnElement;
$fn:"sa_desc"(SaColumnElement col) -> SaColumnElement;
$fn:"sa_case"(&$list[(SaColumnElement, Any)] whens, Option[Any] else_ <- None) -> SaCase;
$fn:"sa_cast"(Any expr, SaType type_) -> SaColumnElement;
$fn:"sa_coalesce"(&$list[Any] args) -> SaColumnElement;
$fn:"sa_union"(&$list[SaSelect] selects) -> SaSelect;
$fn:"sa_union_all"(&$list[SaSelect] selects) -> SaSelect;
$fn:"sa_bindparam"(str key, Option[Any] value <- None) -> SaBindParam;
```

---

# 4. SQLALCHEMY DECLARATIVE ORM, UNIT OF WORK & ALEMBIC (`sqlalchemy::orm`, `alembic`)

```vetra
$cls: "SaRegistry" {
    $field: SaMetaData metadata;
    $static $method: "new"(Option[SaMetaData] metadata <- None) -> SaRegistry;
    $mtd:"configure"(&mut self, bool cascade <- false) -> void;
}

$cls: "DeclarativeBase" {
    $static $field: SaRegistry registry;
    $static $field: SaMetaData metadata;
}

$struct: Mapped[T] { T value; bool loaded; }
$cls: "SaRelationshipProperty" { $field: str target_class; $field: Option[str] back_populates; $field: str cascade; $field: str lazy; }
$cls: "SaMapper"               { $field: str class_name; $field: SaTable mapped_table; $field: $list[SaColumn] primary_key; }
$cls: "SaAliasedClass"         { $field: str alias_name; }
$cls: "SaLoaderOption"         { $field: str strategy; $field: str attr_path; }

$cls: "HybridProperty"   { $static $method: "new"(fn(Any) -> Any getter, Option[fn(Any) -> SaColumnElement] expr <- None) -> HybridProperty; }
$cls: "AssociationProxy" { $static $method: "new"(str target_collection, str attr) -> AssociationProxy; }

$cls: "SaEventBus" {
    $static $method: "listens_for"(Any target, str identifier, fn(Any) -> void handler) -> void;
    $static $method: "remove"(Any target, str identifier, fn(Any) -> void handler) -> void;
}

$cls: "SaSessionTransaction" {
    $field: bool is_active;
    $field: bool nested;
    $mtd:"commit"(&mut self) -> Result[void, DbError];
    $mtd:"rollback"(&mut self) -> Result[void, DbError];
}

$cls: "SaSession" {
    $field: bool autoflush;
    $field: bool expire_on_commit;
    $mtd:"add"(&mut self, Any instance) -> void;
    $mtd:"add_all"(&mut self, &$list[Any] instances) -> void;
    $mtd:"delete"(&mut self, Any instance) -> Result[void, DbError];
    $mtd:"merge"(&mut self, Any instance, bool load <- true) -> Result[Any, DbError];
    $mtd:"get"(&mut self, str entity_name, Any ident, Option[&$list[SaLoaderOption]] options <- None) -> Result[Option[Any], DbError];
    $mtd:"get_one"(&mut self, str entity_name, Any ident) -> Result[Any, DbError];
    $mtd:"execute"(&mut self, Any statement, Option[Any] params <- None) -> Result[SaResult, DbError];
    $mtd:"scalar"(&mut self, Any statement, Option[Any] params <- None) -> Result[Option[Any], DbError];
    $mtd:"scalars"(&mut self, Any statement, Option[Any] params <- None) -> Result[SaScalarResult, DbError];
    $mtd:"flush"(&mut self, Option[&$list[Any]] objects <- None) -> Result[void, DbError];
    $mtd:"refresh"(&mut self, Any instance, Option[&$list[str]] attribute_names <- None) -> Result[void, DbError];
    $mtd:"expire"(&mut self, Any instance) -> void;
    $mtd:"expire_all"(&mut self) -> void;
    $mtd:"expunge"(&mut self, Any instance) -> void;
    $mtd:"expunge_all"(&mut self) -> void;
    $mtd:"begin"(&mut self) -> Result[SaSessionTransaction, DbError];
    $mtd:"begin_nested"(&mut self) -> Result[SaSessionTransaction, DbError];
    $mtd:"bulk_insert_mappings"(&mut self, str mapper_cls, &$list[$dict[str, Any]] mappings) -> Result[void, DbError];
    $mtd:"bulk_update_mappings"(&mut self, str mapper_cls, &$list[$dict[str, Any]] mappings) -> Result[void, DbError];
    $mtd:"commit"(&mut self) -> Result[void, DbError];
    $mtd:"rollback"(&mut self) -> Result[void, DbError];
    $mtd:"close"(&mut self) -> void;
}

$cls: "AsyncSaSession" {
    $mtd:"add"(&mut self, Any instance) -> void;
    $mtd:"add_all"(&mut self, &$list[Any] instances) -> void;
    $async $mtd:"delete"(&mut self, Any instance) -> Result[void, DbError];
    $async $mtd:"merge"(&mut self, Any instance, bool load <- true) -> Result[Any, DbError];
    $async $mtd:"get"(&mut self, str entity_name, Any ident) -> Result[Option[Any], DbError];
    $async $mtd:"execute"(&mut self, Any statement, Option[Any] params <- None) -> Result[SaResult, DbError];
    $async $mtd:"scalar"(&mut self, Any statement, Option[Any] params <- None) -> Result[Option[Any], DbError];
    $async $mtd:"scalars"(&mut self, Any statement, Option[Any] params <- None) -> Result[SaScalarResult, DbError];
    $async $mtd:"flush"(&mut self) -> Result[void, DbError];
    $async $mtd:"refresh"(&mut self, Any instance) -> Result[void, DbError];
    $async $mtd:"commit"(&mut self) -> Result[void, DbError];
    $async $mtd:"rollback"(&mut self) -> Result[void, DbError];
    $async $mtd:"close"(&mut self) -> void;
}

$cls: "SessionMaker"      { $mtd:"call"($self_ref) -> Result[SaSession, DbError]; }
$cls: "AsyncSessionMaker" { $mtd:"call"($self_ref) -> Result[AsyncSaSession, DbError]; }
$cls: "ScopedSession"     { $mtd:"call"($self_ref) -> Result[SaSession, DbError]; $mtd:"remove"(&mut self) -> void; }

$cls: "AlembicConfig"     { $static $method: "new"(str ini_file) -> AlembicConfig; $mtd:"set_main_option"(&mut self, str name, str val) -> void; }
$cls: "AlembicOperations" {
    $static $method: "upgrade"(&AlembicConfig cfg, str revision <- "head") -> Result[void, DbError];
    $static $method: "downgrade"(&AlembicConfig cfg, str revision) -> Result[void, DbError];
    $static $method: "revision"(&AlembicConfig cfg, Option[str] message <- None, bool autogenerate <- true) -> Result[str, DbError];
}

$fn:"mapped_column"(Option[SaType] typ <- None, bool primary_key <- false, bool nullable <- true, bool index <- false, bool unique <- false) -> SaColumn;
$fn:"sa_relationship"(str argument, Option[str] back_populates <- None, str cascade <- "save-update, merge", str lazy <- "select") -> SaRelationshipProperty;
$fn:"sa_sessionmaker"(&SaEngine bind, bool autoflush <- true, bool expire_on_commit <- false) -> SessionMaker;
$fn:"sa_async_sessionmaker"(&AsyncSaEngine bind, bool expire_on_commit <- false) -> AsyncSessionMaker;
$fn:"sa_scoped_session"(SessionMaker factory) -> ScopedSession;
$fn:"sa_aliased"(str entity, Option[str] name <- None) -> SaAliasedClass;
$fn:"object_session"(Any instance) -> Option[SaSession];
$fn:"selectinload"(str attr) -> SaLoaderOption;
$fn:"joinedload"(str attr) -> SaLoaderOption;
$fn:"subqueryload"(str attr) -> SaLoaderOption;
$fn:"lazyload"(str attr) -> SaLoaderOption;
$fn:"raiseload"(str attr) -> SaLoaderOption;
$fn:"noload"(str attr) -> SaLoaderOption;
$fn:"defer"(str attr) -> SaLoaderOption;
$fn:"undefer"(str attr) -> SaLoaderOption;
$fn:"load_only"(&$list[str] attrs) -> SaLoaderOption;
$fn:"with_loader_criteria"(str entity, SaColumnElement where_criteria) -> SaLoaderOption;
```

---

# 5. UNIT OF WORK IDENTITY MAP FSM (`$stmac`) & COMPLETE `$export`

```vetra
$struct: $state_sa_transient  { $id: 0; str cls_name; }
$struct: $state_sa_pending    { $id: 1; str cls_name; }
$struct: $state_sa_persistent { $id: 2; str cls_name; str pk_key; }
$struct: $state_sa_dirty      { $id: 3; $list[str] dirty_attrs; }
$struct: $state_sa_deleted    { $id: 4; str pk_key; }
$struct: $state_sa_detached   { $id: 5; str pk_key; }

$stmac: ($name <- "sa_orm_unit_of_work_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_sa_transient;
    $transition: ($from <- &$state_sa_transient,  $to <- &$state_sa_pending,    $guard <- (session_add_called == true)) { $current_state <- &$state_sa_pending; }
    $transition: ($from <- &$state_sa_pending,    $to <- &$state_sa_persistent, $guard <- (insert_flushed_ok == true)) { $current_state <- &$state_sa_persistent; }
    $transition: ($from <- &$state_sa_persistent, $to <- &$state_sa_dirty,      $guard <- (mapped_attr_mutated == true)) { $current_state <- &$state_sa_dirty; }
    $transition: ($from <- &$state_sa_dirty,      $to <- &$state_sa_persistent, $guard <- (update_flushed_ok == true)) { $current_state <- &$state_sa_persistent; }
    $transition: ($from <- &$state_sa_persistent, $to <- &$state_sa_deleted,    $guard <- (session_delete_called == true)) { $current_state <- &$state_sa_deleted; }
    $transition: ($from <- &$state_sa_deleted,    $to <- &$state_sa_detached,   $guard <- (delete_committed_or_expunged == true)) { $current_state <- &$state_sa_detached; }
    $transition: ($from <- &$state_sa_persistent, $to <- &$state_sa_detached,   $guard <- (session_closed_or_expunged == true)) { $current_state <- &$state_sa_detached; }
}

$export: {
    SaDialectKind, SaPoolKind, SaIsolationLevel,
    SaPool, QueuePool, NullPool, StaticPool, AsyncAdaptedQueuePool,
    SaTransaction, SaRootTransaction, SaNestedTransaction, SaTwoPhaseTransaction,
    SaConnection, AsyncSaConnection, SaEngine, AsyncSaEngine,
    sa_create_engine, sa_create_async_engine, sa_engine_from_config,
    SaType, SaInteger, SaBigInteger, SaSmallInteger, SaString, SaText, SaUnicode,
    SaFloat, SaNumeric, SaBoolean, SaDate, SaDateTime, SaTime, SaInterval,
    SaLargeBinary, SaJSON, SaUUID, SaEnum, SaARRAY,
    SaForeignKey, SaColumn, SaPrimaryKeyConstraint, SaForeignKeyConstraint,
    SaUniqueConstraint, SaCheckConstraint, SaIndex, SaSequence, SaTable, SaMetaData, SaInspector, sa_inspect,
    SaColumnElement, SaBindParam, SaTextClause, SaCTE, SaSubquery, SaAlias, SaJoin, SaCase,
    SaSelect, SaInsert, SaUpdate, SaDelete,
    SaRowMapping, SaRow, SaScalarResult, SaMappingResult, SaResult, SaCursorResult,
    sa_select, sa_insert, sa_update, sa_delete, sa_text, sa_literal, sa_literal_column,
    sa_column, sa_table, sa_func, sa_and, sa_or, sa_not, sa_asc, sa_desc,
    sa_case, sa_cast, sa_coalesce, sa_union, sa_union_all, sa_bindparam,
    SaRegistry, DeclarativeBase, Mapped, SaRelationshipProperty, SaMapper, SaAliasedClass, SaLoaderOption,
    HybridProperty, AssociationProxy, SaEventBus,
    SaSessionTransaction, SaSession, AsyncSaSession, SessionMaker, AsyncSessionMaker, ScopedSession,
    AlembicConfig, AlembicOperations,
    mapped_column, sa_relationship, sa_sessionmaker, sa_async_sessionmaker, sa_scoped_session,
    sa_aliased, object_session, selectinload, joinedload, subqueryload, lazyload, raiseload, noload, defer, undefer, load_only, with_loader_criteria,
    $state_sa_transient, $state_sa_pending, $state_sa_persistent, $state_sa_dirty, $state_sa_deleted, $state_sa_detached,
    sa_orm_unit_of_work_fsm,
    SaFrameKind, SaFrameBound, SaWindow, SaLateral, SaValues, SaTableSample, SaExists, SaMerge, SaDDLElement, SaComputed, SaIdentity, SaServerDefault,
    SaTypeDecorator, SaDialectTypes, SaExecutionOptions, SaEventKind, SaEventRegistry, SaGenericFunction,
    sa_over, sa_window, sa_lateral, sa_values, sa_exists, sa_intersect, sa_except, sa_nullif, sa_extract, sa_tuple, sa_null, sa_true, sa_false, sa_distinct,
    sa_between, sa_any, sa_all, sa_type_coerce, sa_collate, sa_label, sa_bindparam_array, sa_create_table, sa_drop_table, sa_create_index, sa_drop_index,
    sa_create_schema, sa_drop_schema, sa_create_sequence, sa_ddl,
    MappedAsDataclass, SaColumnProperty, SaComposite, SaSynonym, SaQueryExpression, SaInheritance, SaCascade, SaSyncSession, SaRelationshipOptions, SaMapperArgs,
    SaAwaitableAttrs, AsyncScopedSession, SaInstanceState, AlembicOp, AlembicBatchOps, AlembicCommand, AlembicAutogenerateOptions, SqlAlchemyError,
    sa_validates, sa_reconstructor, sa_column_property, sa_composite, sa_synonym, sa_query_expression, sa_with_polymorphic, sa_aliased_flat, sa_contains_eager,
    sa_immediateload, sa_selectin_polymorphic, sa_defaultload, sa_undefer_group, sa_with_expression, sa_orm_insert, sa_orm_update, sa_orm_delete,
    sa_make_transient, sa_make_transient_to_detached, sa_close_all_sessions, sa_configure_mappers, sa_clear_mappers, sa_class_mapper,
    sa_attributes_flag_modified, sa_attributes_set_committed_value, sa_instance_state
};
```

---

# 5B. CORE SQL EXTENSIONS: WINDOWS, SET OPERATIONS, FUNCTIONS, DML FORMS, DDL, EXECUTION OPTIONS & EVENTS (`sqlalchemy::sql` / `sqlalchemy::engine`)

Execution classes (all of sections 1-7): building statements (`sa_select`, `.where`, `.join`, `compile`) is COMPUTE (pure AST construction, no I/O, immutable values); everything that executes (`execute`, `scalar*`, `begin`, `commit`, `Session.*`, `Alembic*`, `MetaData.create_all/reflect`, `SaInspector.*`) is ASYNC and is written in awaited form for the non-`Async*` classes (gap `R2-F4-02`, see [`std-db-library.md`](std-db-library.md) section 8.1). There is no SYNC-GATE API.

```vetra
# ---------- window functions, FILTER, LATERAL, VALUES, EXISTS ----------
$enum: SaFrameKind { Rows, Range, Groups }
$struct: SaFrameBound { Option[i64] offset; bool unbounded; bool current_row; }     # offset None + unbounded = UNBOUNDED, current_row = CURRENT ROW
$cls: "SaWindow" {
    $mtd:"partition_by"(&self, &$list[SaColumnElement] cols) -> SaWindow;
    $mtd:"order_by"(&self, &$list[SaColumnElement] cols) -> SaWindow;
    $mtd:"frame"(&self, SaFrameKind kind, SaFrameBound start, SaFrameBound end) -> SaWindow;
    $mtd:"exclude"(&self, str mode) -> SaWindow;                                    # "current row" | "group" | "ties" | "no others"
}
$cls: "SaColumnElementExt" {
    $mtd:"over"($self_ref, Option[SaWindow] window <- None) -> SaColumnElement;
    $mtd:"filter"($self_ref, SaColumnElement criterion) -> SaColumnElement;         # aggregate FILTER (WHERE ...)
    $mtd:"within_group"($self_ref, &$list[SaColumnElement] order_by) -> SaColumnElement;   # percentile_cont / mode / string_agg ordering
    $mtd:"collate"($self_ref, str collation) -> SaColumnElement;
    $mtd:"op"($self_ref, str operator, SaColumnElement rhs) -> SaColumnElement;     # custom operator (e.g. "@>", "&&", "<->")
    $mtd:"contains"($self_ref, Any other) -> SaColumnElement;
    $mtd:"startswith"($self_ref, str prefix, bool autoescape <- false) -> SaColumnElement;
    $mtd:"endswith"($self_ref, str suffix, bool autoescape <- false) -> SaColumnElement;
    $mtd:"regexp_match"($self_ref, str pattern, Option[str] flags <- None) -> SaColumnElement;
    $mtd:"concat"($self_ref, Any other) -> SaColumnElement;
    $mtd:"is_distinct_from"($self_ref, Any other) -> SaColumnElement;
    $mtd:"is_not_distinct_from"($self_ref, Any other) -> SaColumnElement;
    $mtd:"not_in"($self_ref, &$list[Any] values) -> SaColumnElement;
    $mtd:"nulls_first"($self_ref) -> SaColumnElement;
    $mtd:"nulls_last"($self_ref) -> SaColumnElement;
    $mtd:"any_"($self_ref) -> SaColumnElement;
    $mtd:"all_"($self_ref) -> SaColumnElement;
    $mtd:"distinct"($self_ref) -> SaColumnElement;
}
$cls: "SaLateral"   { $field: $dict[str, SaColumnElement] c; }
$cls: "SaValues"    { $mtd:"data"(&self, &$list[$list[Any]] rows) -> SaValues; $mtd:"alias"($self_ref, str name) -> SaAlias; }
$cls: "SaTableSample" { $static $method: "new"(Any selectable, f64 percent, Option[str] method <- None) -> SaTableSample; }
$cls: "SaExists"    { $mtd:"where"(&self, SaColumnElement criterion) -> SaExists; $mtd:"correlate"(&self, &$list[Any] froms) -> SaExists; }

$cls: "SaSelectExt" {
    $mtd:"lateral"($self_ref, Option[str] name <- None) -> SaLateral;
    $mtd:"scalar_subquery"($self_ref) -> SaColumnElement;
    $mtd:"exists"($self_ref) -> SaExists;
    $mtd:"correlate"(&self, &$list[Any] froms) -> SaSelect;
    $mtd:"correlate_except"(&self, &$list[Any] froms) -> SaSelect;
    $mtd:"fetch"(&self, u64 count, bool with_ties <- false, bool percent <- false) -> SaSelect;     # FETCH FIRST n ROWS ONLY | WITH TIES
    $mtd:"distinct_on"(&self, &$list[SaColumnElement] cols) -> SaSelect;                            # PostgreSQL DISTINCT ON
    $mtd:"slice"(&self, u64 start, u64 stop) -> SaSelect;
    $mtd:"add_columns"(&self, &$list[SaColumnElement] cols) -> SaSelect;
    $mtd:"with_only_columns"(&self, &$list[SaColumnElement] cols) -> SaSelect;
    $mtd:"column_descriptions"($self_ref) -> $list[$dict[str, Any]];
    $mtd:"execution_options"(&self, &SaExecutionOptions opts) -> SaSelect;
    $mtd:"prefix_with"(&self, str hint) -> SaSelect;
    $mtd:"with_hint"(&self, SaTable table, str text, Option[SaDialectKind] dialect <- None) -> SaSelect;   # MSSQL/Oracle/MySQL table hints
    $mtd:"intersect"(&self, SaSelect other) -> SaSelect;
    $mtd:"intersect_all"(&self, SaSelect other) -> SaSelect;
    $mtd:"except_"(&self, SaSelect other) -> SaSelect;
    $mtd:"except_all"(&self, SaSelect other) -> SaSelect;
    $mtd:"union_"(&self, SaSelect other) -> SaSelect;
    $mtd:"union_all_"(&self, SaSelect other) -> SaSelect;
}

$fn:"sa_over"(SaColumnElement fn_call, Option[&$list[SaColumnElement]] partition_by <- None, Option[&$list[SaColumnElement]] order_by <- None) -> SaColumnElement;
$fn:"sa_window"() -> SaWindow;
$fn:"sa_lateral"(Any selectable, Option[str] name <- None) -> SaLateral;
$fn:"sa_values"(&$list[SaColumn] columns, str name) -> SaValues;
$fn:"sa_exists"(Any selectable) -> SaExists;
$fn:"sa_intersect"(&$list[SaSelect] selects) -> SaSelect;
$fn:"sa_except"(&$list[SaSelect] selects) -> SaSelect;
$fn:"sa_nullif"(Any a, Any b) -> SaColumnElement;
$fn:"sa_extract"(str field, Any expr) -> SaColumnElement;
$fn:"sa_tuple"(&$list[Any] elems) -> SaColumnElement;
$fn:"sa_null"() -> SaColumnElement;
$fn:"sa_true"() -> SaColumnElement;
$fn:"sa_false"() -> SaColumnElement;
$fn:"sa_distinct"(SaColumnElement c) -> SaColumnElement;
$fn:"sa_between"(SaColumnElement c, Any lo, Any hi, bool symmetric <- false) -> SaColumnElement;
$fn:"sa_any"(Any expr) -> SaColumnElement;
$fn:"sa_all"(Any expr) -> SaColumnElement;
$fn:"sa_type_coerce"(Any expr, SaType typ) -> SaColumnElement;
$fn:"sa_collate"(SaColumnElement c, str collation) -> SaColumnElement;
$fn:"sa_label"(str name, Any element) -> SaColumnElement;
$fn:"sa_bindparam_array"(str key, &$list[Any] values) -> SaBindParam;          # expanding IN (...) parameter

# SQL function registry: sa_func(name, args) resolves GenericFunction subclasses below; return types are derived from arguments
$enum: SaGenericFunction {
    Count, Sum, Avg, Min, Max, Now, CurrentDate, CurrentTime, CurrentTimestamp, LocalTime, LocalTimestamp,
    Coalesce, Char_length, Concat, Random, Rank, DenseRank, PercentRank, CumeDist, RowNumber, Ntile, Lag, Lead,
    FirstValue, LastValue, NthValue, Mode, PercentileCont, PercentileDisc, ArrayAgg, StringAgg, JsonAgg, GroupingSets, Rollup, Cube,
    CurrentUser, SessionUser, User, Cast, Extract, GenRandomUuid
}

# ---------- DML forms ----------
$cls: "SaInsertExt" {
    $mtd:"from_select"(&self, &$list[str] names, SaSelect select, bool include_defaults <- true) -> SaInsert;
    $mtd:"inline"(&self) -> SaInsert;
    $mtd:"with_cte"(&self, SaCTE cte) -> SaInsert;
    $mtd:"on_duplicate_key_update"(&self, &$dict[str, Any] set_) -> SaInsert;                       # MySQL/MariaDB dialect
    $mtd:"on_conflict_do_update_where"(&self, &$list[str] index_elements, &$dict[str, Any] set_, SaColumnElement where_) -> SaInsert;
    $mtd:"on_conflict_on_constraint"(&self, str constraint_name) -> SaInsert;                      # PostgreSQL
    $mtd:"values_many"(&self, &$list[$dict[str, Any]] rows) -> SaInsert;                           # multi-VALUES
}
$cls: "SaUpdateExt" {
    $mtd:"from_"(&self, &$list[Any] froms) -> SaUpdate;                                              # UPDATE .. FROM (PG/SQLite/MSSQL)
    $mtd:"ordered_values"(&self, &$list[(str, Any)] pairs) -> SaUpdate;                              # MySQL SET order matters
    $mtd:"with_hint"(&self, str text) -> SaUpdate;
    $mtd:"execution_options"(&self, &SaExecutionOptions opts) -> SaUpdate;
}
$cls: "SaDeleteExt" {
    $mtd:"using"(&self, &$list[Any] froms) -> SaDelete;                                              # DELETE .. USING (PG), multi-table (MySQL)
    $mtd:"with_hint"(&self, str text) -> SaDelete;
}
$cls: "SaMerge"  { $static $method: "new"(SaTable target, Any source, SaColumnElement on) -> SaMerge; $mtd:"when_matched_update"(&self, &$dict[str, Any] set_) -> SaMerge; $mtd:"when_matched_delete"(&self) -> SaMerge; $mtd:"when_not_matched_insert"(&self, &$dict[str, Any] vals) -> SaMerge; }   # MERGE (Oracle/MSSQL/PG 15+)

# ---------- DDL constructs ----------
$cls: "SaDDLElement" { $mtd:"compile"($self_ref, Option[SaDialectKind] dialect <- None) -> str; $mtd:"execute_if"(&self, SaDialectKind dialect) -> SaDDLElement; }
$fn:"sa_create_table"(SaTable t, bool if_not_exists <- false) -> SaDDLElement;
$fn:"sa_drop_table"(SaTable t, bool if_exists <- false) -> SaDDLElement;
$fn:"sa_create_index"(SaIndex i, bool if_not_exists <- false) -> SaDDLElement;
$fn:"sa_drop_index"(SaIndex i, bool if_exists <- false) -> SaDDLElement;
$fn:"sa_create_schema"(str name, bool if_not_exists <- false) -> SaDDLElement;
$fn:"sa_drop_schema"(str name, bool cascade <- false) -> SaDDLElement;
$fn:"sa_create_sequence"(SaSequence s) -> SaDDLElement;
$fn:"sa_ddl"(str statement) -> SaDDLElement;
$cls: "SaComputed"   { $static $method: "new"(str sqltext, bool persisted <- true) -> SaComputed; }     # GENERATED ALWAYS AS (...) STORED|VIRTUAL
$cls: "SaIdentity"   { $static $method: "new"(bool always <- false, i64 start <- 1i64, i64 increment <- 1i64, Option[i64] minvalue <- None, Option[i64] maxvalue <- None, bool cycle <- false) -> SaIdentity; }
$cls: "SaServerDefault" { $static $method: "new"(str sqltext) -> SaServerDefault; }
$cls: "SaTypeDecorator" {                                                                               # user-defined column types
    $field: SaType impl_type;
    $mtd:"process_bind_param"(&self, Any value, SaDialectKind dialect) -> Result[Any, DbDataError];
    $mtd:"process_result_value"(&self, Any value, SaDialectKind dialect) -> Result[Any, DbDataError];
    $mtd:"cache_ok"($self_ref) -> bool;                                                                 # must be true for statement-cache eligibility
}
$cls: "SaDialectTypes" {                                                                                # dialect-specific types
    $static $method: "pg_jsonb"() -> SaType;  $static $method: "pg_hstore"() -> SaType;  $static $method: "pg_inet"() -> SaType;  $static $method: "pg_cidr"() -> SaType;
    $static $method: "pg_tsvector"() -> SaType;  $static $method: "pg_int4range"() -> SaType;  $static $method: "pg_tstzrange"() -> SaType;  $static $method: "pg_citext"() -> SaType;
    $static $method: "mysql_tinyint"(Option[u8] display <- None, bool unsigned <- false) -> SaType;  $static $method: "mysql_mediumtext"() -> SaType;  $static $method: "mysql_set"(&$list[str] values) -> SaType;  $static $method: "mysql_year"() -> SaType;
    $static $method: "oracle_number"(u8 precision, i8 scale) -> SaType;  $static $method: "oracle_raw"(u32 length) -> SaType;  $static $method: "oracle_vector"(u32 dims, str fmt) -> SaType;
    $static $method: "mssql_uniqueidentifier"() -> SaType;  $static $method: "mssql_money"() -> SaType;  $static $method: "mssql_datetimeoffset"() -> SaType;
}

# ---------- execution options & events ----------
$struct: SaExecutionOptions {
    Option[SaIsolationLevel] isolation_level;
    bool stream_results;                 # server-side cursor; rows pulled in yield_per batches
    Option[u32] yield_per;               # batch size for ORM/Core streaming, default None
    Option[u32] max_row_buffer;
    bool insertmanyvalues_page_size_set; # when true, insertmanyvalues_page_size is honoured
    u32  insertmanyvalues_page_size;     # default 1000 rows per INSERT .. VALUES batch
    Option[$dict[str, str]] schema_translate_map;
    bool populate_existing;              # ORM: overwrite identity-map state
    bool autoflush;                      # ORM
    Option[u32] timeout_ms;              # statement timeout, enforced via driver cancel
    bool compiled_cache_enabled;         # default true
    u32  compiled_cache_size;            # default 500 (LRU)
    bool no_parameters;
}
$enum: SaEventKind {
    BeforeCursorExecute, AfterCursorExecute, HandleError, Connect, FirstConnect, Checkout, Checkin, Close, Reset, Begin, Commit, Rollback,
    BeforeFlush, AfterFlush, AfterFlushPostexec, BeforeCommit, AfterCommit, AfterRollback, AfterBeginTransaction, AfterTransactionEnd, PersistentToDetached, PendingToPersistent, LoadedAsPersistent, DoOrmExecute,
    BeforeInsert, AfterInsert, BeforeUpdate, AfterUpdate, BeforeDelete, AfterDelete, InstrumentClass, SetAttribute, Init, Load, Refresh, Expire,
    BeforeCreate, AfterCreate, BeforeDrop, AfterDrop, ColumnReflect
}
$cls: "SaEventRegistry" {
    $static $method: "listen"(Any target, SaEventKind kind, fn(Any) -> void handler, bool once <- false, bool raw <- false, bool propagate <- false, bool retval <- false) -> void;
    $static $method: "contains"(Any target, SaEventKind kind, fn(Any) -> void handler) -> bool;
}
```

`SaColumnElementExt`, `SaSelectExt`, `SaInsertExt`, `SaUpdateExt`, `SaDeleteExt` are the extension method groups of `SaColumnElement`, `SaSelect`, `SaInsert`, `SaUpdate`, `SaDelete` of section 3 (split only to keep this section reviewable); `SaSessionExt`/`AsyncSaSessionExt` likewise extend `SaSession`/`AsyncSaSession`.

Event handlers run on the `$routine` that triggered them (flush handlers run inside the flush; they must not call `execute` on the same session: the guard raises `ERR_SQL_ALCHEMY_INVALID_REQUEST`). `SaEventKind::DoOrmExecute` may short-circuit a statement (cache layer) by returning `Some(result)`.

---

# 5C. ORM MAPPING DEPTH, INHERITANCE, LOADING STRATEGIES, ASYNC SESSION & ALEMBIC OPERATIONS (`sqlalchemy::orm`, `sqlalchemy::asyncio`, `alembic`)

```vetra
# ---------- mapping constructs ----------
$cls: "MappedAsDataclass" { $field: bool init; $field: bool repr; $field: bool eq; $field: bool order; $field: bool kw_only; $field: bool slots; }
$cls: "SaColumnProperty" { $static $method: "new"(Any expression, Option[SaType] typ <- None, bool deferred <- false, bool active_history <- false) -> SaColumnProperty; }   # column_property
$cls: "SaComposite"      { $static $method: "new"(str class_name, &$list[SaColumn] columns) -> SaComposite; }
$cls: "SaSynonym"        { $static $method: "new"(str name) -> SaSynonym; }
$cls: "SaQueryExpression"{ $static $method: "new"(Option[SaColumnElement] default_expr <- None) -> SaQueryExpression; }
$fn:"sa_validates"(&$list[str] attrs, bool include_removes <- false, bool include_backrefs <- true) -> fn(Any) -> Any;
$fn:"sa_reconstructor"() -> fn(Any) -> Any;                                                  # called after load, not after __init__
$fn:"sa_column_property"(Any expression, Option[SaType] typ <- None, bool deferred <- false) -> SaColumnProperty;
$fn:"sa_composite"(str class_name, &$list[SaColumn] columns) -> SaComposite;
$fn:"sa_synonym"(str name) -> SaSynonym;
$fn:"sa_query_expression"(Option[SaColumnElement] default_expr <- None) -> SaQueryExpression;
$fn:"sa_with_polymorphic"(str base, Any classes, Option[Any] selectable <- None, bool flat <- false) -> SaAliasedClass;
$fn:"sa_aliased_flat"(str entity, Option[str] name <- None, bool flat <- true) -> SaAliasedClass;
$fn:"sa_contains_eager"(str attr) -> SaLoaderOption;
$fn:"sa_immediateload"(str attr) -> SaLoaderOption;
$fn:"sa_selectin_polymorphic"(str base, &$list[str] classes) -> SaLoaderOption;
$fn:"sa_defaultload"(str attr) -> SaLoaderOption;
$fn:"sa_undefer_group"(str group) -> SaLoaderOption;
$fn:"sa_with_expression"(str attr, SaColumnElement expr) -> SaLoaderOption;
$fn:"sa_orm_insert"(str entity) -> SaInsert;                                                 # ORM-enabled bulk INSERT via Session.execute
$fn:"sa_orm_update"(str entity) -> SaUpdate;                                                 # synchronize_session = evaluate|fetch|auto|none
$fn:"sa_orm_delete"(str entity) -> SaDelete;

$enum: SaInheritance { Single, Joined, Concrete }
$enum: SaCascade { SaveUpdate, Merge, Expunge, Delete, DeleteOrphan, Refresh, All }
$enum: SaSyncSession { Auto, Evaluate, Fetch, None }

$struct: SaRelationshipOptions {
    Option[str] secondary;               # association table name
    Option[str] primaryjoin;  Option[str] secondaryjoin;
    Option[str] order_by;  Option[str] collection_class;     # "list" | "set" | "dict(keyfn)" | "ordering_list"
    bool viewonly;  bool uselist;  bool passive_deletes;  bool passive_updates;  bool single_parent;
    bool post_update;  Option[str] backref;  bool sync_backref;
    $list[SaCascade] cascade;            # default [SaveUpdate, Merge]; DeleteOrphan requires Delete
    str lazy;                            # select | joined | selectin | subquery | immediate | raise | raise_on_sql | noload | dynamic | write_only
    Option[u32] join_depth;
}
$struct: SaMapperArgs {
    SaInheritance inheritance;  Option[str] polymorphic_on;  Option[str] polymorphic_identity;  bool polymorphic_load_inline;
    Option[str] version_id_col;  Option[str] version_id_generator;      # optimistic locking: UPDATE .. WHERE version = ?, rowcount mismatch -> StaleDataError
    bool eager_defaults;  bool confirm_deleted_rows;  Option[$list[str]] primary_key;  Option[$list[str]] include_properties;  Option[$list[str]] exclude_properties;
}

# ---------- Session depth ----------
$cls: "SaSessionExt" {
    $mtd:"no_autoflush"(&mut self) -> SaNoAutoflushGuard;                       # RAII: restores autoflush on $drop
    $mtd:"in_transaction"($self_ref) -> bool;
    $mtd:"in_nested_transaction"($self_ref) -> bool;
    $mtd:"is_modified"($self_ref, Any instance, bool include_collections <- true) -> bool;
    $mtd:"new_instances"($self_ref) -> $set[Any];
    $mtd:"dirty_instances"($self_ref) -> $set[Any];
    $mtd:"deleted_instances"($self_ref) -> $set[Any];
    $mtd:"identity_map_len"($self_ref) -> u64;
    $mtd:"get_bind"($self_ref, Option[str] mapper <- None) -> Option[SaEngine];
    $mtd:"connection"(&mut self) -> Result[SaConnection, DbError];
    $mtd:"stream"(&mut self, Any statement, Option[Any] params <- None) -> $iter[Result[SaRow, DbError]];       # server-side cursor; ASYNC form on AsyncSaSession
    $mtd:"refresh_with_for_update"(&mut self, Any instance, bool nowait <- false, bool skip_locked <- false) -> Result[void, DbError];
    $mtd:"enable_relationship_loading"(&mut self, Any instance) -> void;
    $mtd:"bulk_save_objects"(&mut self, &$list[Any] objects, bool return_defaults <- false) -> Result[void, DbError];
    $mtd:"invalidate"(&mut self) -> void;
    $mtd:"reset"(&mut self) -> void;
    $mtd:"close_all"() -> void;
    $mtd:"make_transient"(&mut self, Any instance) -> void;
    $mtd:"make_transient_to_detached"(&mut self, Any instance) -> void;
}
$cls: "AsyncSaSessionExt" {
    $async $mtd:"stream"(&mut self, Any statement, Option[Any] params <- None) -> $iter[Result[SaRow, DbError]];
    $async $mtd:"stream_scalars"(&mut self, Any statement) -> $iter[Result[Any, DbError]];
    $async $mtd:"run_sync"(&mut self, fn(&mut SaSession) -> Any sync_fn) -> Result[Any, DbError];
    $async $mtd:"begin"(&mut self) -> Result[SaSessionTransaction, DbError];
    $async $mtd:"begin_nested"(&mut self) -> Result[SaSessionTransaction, DbError];
    $async $mtd:"connection"(&mut self) -> Result[AsyncSaConnection, DbError];
    $async $mtd:"get_one"(&mut self, str entity_name, Any ident) -> Result[Any, DbError];
    $async $mtd:"expire_all_async"(&mut self) -> void;
    $async $mtd:"aclose"(&mut self) -> void;
    $mtd:"awaitable_attrs"($self_ref, Any instance) -> SaAwaitableAttrs;         # AsyncAttrs: `await obj.awaitable_attrs.orders`
}
$cls: "AsyncScopedSession" { $mtd:"call"($self_ref) -> Result[AsyncSaSession, DbError]; $async $mtd:"remove"(&mut self) -> void; $static $method: "new"(AsyncSessionMaker factory, fn() -> u64 scopefunc) -> AsyncScopedSession; }
$cls: "SaAwaitableAttrs" { $async $mtd:"load"(&self, str attr) -> Result[Any, DbError]; }
$fn:"sa_make_transient"(Any instance) -> void;
$fn:"sa_make_transient_to_detached"(Any instance) -> void;
$fn:"sa_close_all_sessions"() -> void;
$fn:"sa_configure_mappers"() -> Result[void, DbError];
$fn:"sa_clear_mappers"() -> void;
$fn:"sa_class_mapper"(str entity) -> Result[SaMapper, DbError];
$fn:"sa_attributes_flag_modified"(Any instance, str key) -> void;
$fn:"sa_attributes_set_committed_value"(Any instance, str key, Any value) -> void;
$fn:"sa_instance_state"(Any instance) -> SaInstanceState;
$struct: SaInstanceState { str key; bool transient; bool pending; bool persistent; bool detached; bool deleted; bool modified; bool expired; $list[str] unloaded; }

# ---------- Alembic operations (alembic.op / alembic.command / MigrationContext) ----------
$cls: "AlembicOp" {
    $static $method: "create_table"(str name, &$list[SaColumn] cols, Option[str] schema <- None) -> Result[void, DbError];
    $static $method: "drop_table"(str name, Option[str] schema <- None) -> Result[void, DbError];
    $static $method: "rename_table"(str old, str new_, Option[str] schema <- None) -> Result[void, DbError];
    $static $method: "add_column"(str table, SaColumn column, Option[str] schema <- None) -> Result[void, DbError];
    $static $method: "drop_column"(str table, str column, Option[str] schema <- None) -> Result[void, DbError];
    $static $method: "alter_column"(str table, str column, Option[SaType] type_ <- None, Option[bool] nullable <- None, Option[str] server_default <- None, Option[str] new_column_name <- None) -> Result[void, DbError];
    $static $method: "create_index"(str name, str table, &$list[str] columns, bool unique <- false) -> Result[void, DbError];
    $static $method: "drop_index"(str name, Option[str] table <- None) -> Result[void, DbError];
    $static $method: "create_foreign_key"(str name, str source, str referent, &$list[str] local_cols, &$list[str] remote_cols, Option[str] ondelete <- None) -> Result[void, DbError];
    $static $method: "create_unique_constraint"(str name, str table, &$list[str] cols) -> Result[void, DbError];
    $static $method: "create_check_constraint"(str name, str table, SaColumnElement condition) -> Result[void, DbError];
    $static $method: "create_primary_key"(str name, str table, &$list[str] cols) -> Result[void, DbError];
    $static $method: "drop_constraint"(str name, str table, Option[str] type_ <- None) -> Result[void, DbError];
    $static $method: "execute"(Any sqltext) -> Result[void, DbError];
    $static $method: "bulk_insert"(SaTable table, &$list[$dict[str, Any]] rows) -> Result[void, DbError];
    $static $method: "batch_alter_table"(str table, Option[str] recreate <- None) -> AlembicBatchOps;      # SQLite "move and copy"
    $static $method: "get_bind"() -> SaConnection;
    $static $method: "f"(str name) -> str;                                                                     # naming-convention token
}
$cls: "AlembicBatchOps" { $mtd:"add_column"(&mut self, SaColumn c) -> void; $mtd:"drop_column"(&mut self, str name) -> void; $mtd:"alter_column"(&mut self, str name, Option[SaType] type_ <- None, Option[bool] nullable <- None) -> void; $mtd:"create_index"(&mut self, str name, &$list[str] cols) -> void; $mtd:"drop_constraint"(&mut self, str name) -> void; }
$cls: "AlembicCommand" {
    $static $method: "init"(&AlembicConfig cfg, str directory, str template <- "generic") -> Result[void, DbError];
    $static $method: "current"(&AlembicConfig cfg, bool verbose <- false) -> Result[$list[str], DbError];
    $static $method: "heads"(&AlembicConfig cfg, bool verbose <- false) -> Result[$list[str], DbError];
    $static $method: "branches"(&AlembicConfig cfg) -> Result[$list[str], DbError];
    $static $method: "history"(&AlembicConfig cfg, Option[str] rev_range <- None) -> Result[$list[str], DbError];
    $static $method: "stamp"(&AlembicConfig cfg, str revision, bool purge <- false) -> Result[void, DbError];
    $static $method: "merge"(&AlembicConfig cfg, &$list[str] revisions, Option[str] message <- None) -> Result[str, DbError];
    $static $method: "check"(&AlembicConfig cfg) -> Result[void, DbError];                                     # fails if autogenerate would produce ops
    $static $method: "show"(&AlembicConfig cfg, str revision) -> Result[str, DbError];
    $static $method: "ensure_version"(&AlembicConfig cfg) -> Result[void, DbError];
    $static $method: "edit"(&AlembicConfig cfg, str revision) -> Result[void, DbError];
}
$struct: AlembicAutogenerateOptions { bool compare_type; bool compare_server_default; bool include_schemas; bool render_as_batch; Option[str] version_table; Option[str] version_table_schema; bool transaction_per_migration; bool transactional_ddl; }
```

## 5C.1 ORM instance lifecycle (state mapping)

| SQLAlchemy state | Vetra `$stmac` state (section 5) | Entered by | `SaInstanceState` flags |
| :--- | :--- | :--- | :--- |
| transient | `$state_sa_transient` | construction, `make_transient` | `transient` |
| pending | `$state_sa_pending` | `Session.add` | `pending` |
| persistent | `$state_sa_persistent` (clean) / `$state_sa_dirty` (mutated) | flush INSERT / load / refresh | `persistent`, `modified` when dirty |
| deleted | `$state_sa_deleted` | `Session.delete` + flush | `deleted` |
| detached | `$state_sa_detached` | commit of delete, `expunge`, `close` | `detached`, `unloaded` lists attributes that can no longer be loaded (access raises `ERR_SQL_ALCHEMY_DETACHED_INSTANCE`) |

## 5C.2 Worked example: joined inheritance, optimistic lock, window query, streaming, Alembic

```vetra
at $env:$path::$default <- "std.sqlalchemy" get { "sa_create_async_engine", "sa_async_sessionmaker", "sa_select", "sa_func", "sa_window", "SaExecutionOptions", "AlembicCommand", "AlembicConfig" }

$async $fn:"top_orders_per_customer"(&AsyncSaEngine engine) -> Result[u64, DbError] {
    $var: AsyncSessionMaker maker <- sa_async_sessionmaker(engine, false);
    $var: AsyncSaSession session <- maker.call()?;
    # rank orders per customer by total, keep top 3 (window function inside a CTE)
    $var: SaWindow w <- sa_window().partition_by([sa_column("customer_id", None)]).order_by([sa_desc(sa_column("total", None))]);
    $var: SaCTE ranked <- sa_select([sa_column("id", None), sa_column("customer_id", None), sa_column("total", None),
                                   sa_func("rank", []).over(Some(w)).label("rk")]).select_from(sa_table("orders", ["id", "customer_id", "total"])).cte(Some("ranked"), false);
    $var: SaSelect stmt <- sa_select([ranked.c["id"], ranked.c["total"]]).where(ranked.c["rk"].op("<=", sa_literal(3i64, None)));
    $var: SaExecutionOptions opts <- SaExecutionOptions { stream_results: true, yield_per: Some(500u32), compiled_cache_enabled: true, compiled_cache_size: 500u32 };
    $var: u64 n <- 0u64;
    for ($var: Result[SaRow, DbError] row in session.stream(stmt.execution_options(&opts), None).await) {
        $var: SaRow r <- row?;
        n <- n + 1u64;
    }
    session.commit().await?;
    $ret Ok(n);
}

$async $fn:"migrate_to_head"(str ini_path) -> Result[void, DbError] {
    $var: AlembicConfig cfg <- AlembicConfig::new(ini_path);
    AlembicCommand::check(&cfg).await?;            # refuse to run when models and DB diverge (CI gate)
    $ret AlembicOperations::upgrade(&cfg, "head").await;
}
```

---

# 6. END-TO-END WORKED EXAMPLE (basic; extended example in 5C.2)

```vetra
at $env:$path::$default <- "std.sqlalchemy" get { "sa_create_async_engine", "sa_async_sessionmaker", "sa_select", "selectinload" }

$async $fn:"sqlalchemy_core_and_orm_demo"() -> Result[void, DbError] {
    $var: AsyncSaEngine engine <- sa_create_async_engine("postgresql+asyncpg://localhost/vetra", false, 8u32, 16u32, true)?;
    $var: AsyncSessionMaker maker <- sa_async_sessionmaker(&engine, false);
    $var: AsyncSaSession session <- maker.call()?;
    $var: SaSelect stmt <- sa_select(["User"]).options([selectinload("orders")]).limit(25u64);
    $var: SaResult res <- session.execute(stmt, None).await?;
    session.commit().await?;
    engine.dispose().await;
    $ret Ok(());
}
```

---

# 7. EXTENDED API REFERENCE: ERRORS, OWNERSHIP, EDGE CASES, PERFORMANCE, PARITY & TESTS (`$std::sqlalchemy`)

## 7.1 Error enum `SqlAlchemyError` (`E8050..E8069`)

> **Convention (`ERR-RANGE`)**: `SqlAlchemyError` -> `@error_band("E8050..E8069")` (slot of [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) section 8.12, prefix `ERR_SQL_ALCHEMY_`). All 20 slots are used. Database-level failures raised by the driver remain the PEP 249 structs of [`std-db-library.md`](std-db-library.md) section 5B and are wrapped, never re-coded: `SqlAlchemyError` only classifies SQLAlchemy-layer faults. The legacy structs `StaleDataError` (E8011), `NoResultFound` (E8012), `MultipleResultsFound` (E8013), `ObjectDeletedError` (E8014) keep their reserved codes; the enum variants below are the symbolic classification (`kind()`), not alternative numbers.

```vetra
@error_band("E8050..E8069")
$enum: SqlAlchemyError : u16 {
    ERR_SQL_ALCHEMY_NO_RESULT_FOUND           = 8050,   # one() / scalar_one() found 0 rows
    ERR_SQL_ALCHEMY_MULTIPLE_RESULTS_FOUND    = 8051,   # one() / scalar_one_or_none() found > 1 rows
    ERR_SQL_ALCHEMY_DETACHED_INSTANCE         = 8052,   # unloaded attribute accessed after the Session closed / instance expunged
    ERR_SQL_ALCHEMY_STALE_DATA                = 8053,   # version_id_col or UPDATE/DELETE rowcount mismatch on flush
    ERR_SQL_ALCHEMY_CIRCULAR_DEPENDENCY       = 8054,   # unit-of-work topological sort found an unresolvable FK cycle (use post_update)
    ERR_SQL_ALCHEMY_MISSING_GREENLET          = 8055,   # implicit lazy load on AsyncSaSession without eager loader / awaitable_attrs
    ERR_SQL_ALCHEMY_ALEMBIC_REVISION          = 8056,   # multiple heads, missing revision script, or branch conflict
    ERR_SQL_ALCHEMY_INVALID_REQUEST           = 8057,   # API used in the wrong state (execute inside flush event, begin on active TX)
    ERR_SQL_ALCHEMY_ARGUMENT                  = 8058,   # bad argument combination (DeleteOrphan without Delete, unknown loader strategy)
    ERR_SQL_ALCHEMY_COMPILE                   = 8059,   # statement cannot be compiled for the dialect (unsupported RETURNING, DISTINCT ON)
    ERR_SQL_ALCHEMY_UNMAPPED_INSTANCE         = 8060,   # add()/delete() of an object whose class is not mapped
    ERR_SQL_ALCHEMY_FLUSH                     = 8061,   # flush failed; the session transaction is in "inactive" state until rollback()
    ERR_SQL_ALCHEMY_OBJECT_DELETED            = 8062,   # refresh/lazy load of an instance whose row no longer exists
    ERR_SQL_ALCHEMY_INACTIVE_TRANSACTION      = 8063,   # operation attempted on a transaction that must first be rolled back
    ERR_SQL_ALCHEMY_NO_REFERENCED_TABLE       = 8064,   # ForeignKey target not present in MetaData at create time
    ERR_SQL_ALCHEMY_REFLECTION                = 8065,   # reflection failed (table not found, unsupported type with strict reflection)
    ERR_SQL_ALCHEMY_POOL_EXHAUSTED            = 8066,   # QueuePool pool_size + max_overflow exhausted past pool_timeout
    ERR_SQL_ALCHEMY_ASYNC_MISUSE              = 8067,   # sync API called on an async engine/session outside run_sync
    ERR_SQL_ALCHEMY_DIALECT_UNSUPPORTED       = 8068,   # URL scheme / driver pair not registered
    ERR_SQL_ALCHEMY_MIGRATION_FAILED          = 8069    # a migration step raised; transaction (if transactional DDL) rolled back
}
```

| Legacy variant (round 1) | Now |
| :--- | :--- |
| `NoResultFound`=8050 | `ERR_SQL_ALCHEMY_NO_RESULT_FOUND` |
| `MultipleResultsFound`=8051 | `ERR_SQL_ALCHEMY_MULTIPLE_RESULTS_FOUND` |
| `DetachedInstance`=8052 | `ERR_SQL_ALCHEMY_DETACHED_INSTANCE` |
| `StaleDataError`=8053 | `ERR_SQL_ALCHEMY_STALE_DATA` |
| `CircularDependency`=8054 | `ERR_SQL_ALCHEMY_CIRCULAR_DEPENDENCY` |
| `MissingGreenlet`=8055 | `ERR_SQL_ALCHEMY_MISSING_GREENLET` (Vetra has no greenlets; the name is retained for parity, the cause is "lazy load needs an `await`") |
| `AlembicRevisionError`=8056 | `ERR_SQL_ALCHEMY_ALEMBIC_REVISION` |

## 7.2 Ownership, tiers, thread-safety & complexity

| Type / Class | Ownership & unit of work | `$vmem` tier | Thread-safety | Complexity / notes |
| :--- | :--- | :--- | :--- | :--- |
| `SaEngine` / `AsyncSaEngine` | owns dialect + pool (`pool_size` 5, `max_overflow` 10, `pool_timeout` 30 s, `pool_recycle` -1, `pool_pre_ping`); `dispose` closes idle sockets and invalidates checked-out ones on return | pool metadata `$tier2_dram` | `Sync`; one engine per DB per process | compiled-SQL cache LRU(500) keyed by AST structure hash: lookup O(1), compile O(nodes) |
| `SaConnection` / `AsyncSaConnection` | borrows a pool slot; `close` returns it with reset-on-return (rollback) | row buffer `$tier2_dram` | not `Sync` (one in-flight statement) | execute O(1) + O(rows) |
| `SaSession` / `AsyncSaSession` | owns identity map + new/dirty/deleted sets; `commit` runs flush then COMMIT; `expire_on_commit` false by default | identity map `$tier2_dram` (weak by default: unreferenced clean instances are collectable) | **not** `Sync`; one session per request / `$routine` | flush: dirty detection O(dirty), unit-of-work topological sort O(V+E) over mapped tables |
| `SaSelect`/`SaInsert`/... statement ASTs | immutable, structurally shared (`Shared[Node]`); builder methods return new statements | arena `$tier2_dram` | `Sync` | each builder O(1) amortised (persistent structure) |
| `SaLoaderOption` | attached to statement; immutable | - | `Sync` | `raiseload("*")` turns any implicit load into `ERR_SQL_ALCHEMY_INVALID_REQUEST` |
| `SaMetaData` / `SaTable` | owns tables; reflection fills it | `$tier2_dram` | `Sync` after construction; `reflect` needs `&mut` | `create_all` topologically sorts FK graph O(T+F) |
| `AlembicConfig` / scripts | owns script directory handle | - | single-threaded per migration run (advisory DB lock) | upgrade steps run in revision order |

## 7.3 Edge cases & normative behaviours

| Case | Required behaviour |
| :--- | :--- |
| Lazy load on `AsyncSaSession` | fails with `ERR_SQL_ALCHEMY_MISSING_GREENLET` unless `selectinload`/`joinedload`/`awaitable_attrs` is used |
| `scalar_one_or_none()` on 2 rows | `Err(ERR_SQL_ALCHEMY_MULTIPLE_RESULTS_FOUND)` |
| `begin_nested()` rollback | rolls back to the SAVEPOINT only; outer transaction stays active; the nested objects' state is expired |
| flush failure | session transaction becomes inactive: only `rollback()` is accepted (`ERR_SQL_ALCHEMY_INACTIVE_TRANSACTION` otherwise) |
| `expire_on_commit = true` + detached instance | attribute access on expired attrs after close raises `ERR_SQL_ALCHEMY_DETACHED_INSTANCE`; default false avoids the trap |
| `version_id_col` mismatch | `UPDATE .. WHERE id=? AND version=?` rowcount 0 -> `StaleDataError` (E8011 / `ERR_SQL_ALCHEMY_STALE_DATA`); never silently overwrites |
| `insertmanyvalues` | multi-row ORM/Core INSERT is batched `insertmanyvalues_page_size` (1000) rows per statement; with RETURNING rows are matched back by sentinel columns so primary keys are assigned in input order |
| `in_()` with 0 values | renders an always-false expression (`1 != 1`), never invalid SQL |
| `in_()` with > driver parameter limit (PG 32767, SQLite 32766/999 old, MSSQL 2100) | expanding bindparam is split into `IN` chunks joined with `OR`; or use `sa_bindparam_array` with `= ANY($1)` on PostgreSQL |
| DISTINCT ON / RETURNING on unsupported dialect | `ERR_SQL_ALCHEMY_COMPILE` at compile time, not at execution |
| `stream_results` on a driver without server-side cursors | falls back to buffered fetch with a `$warn` diagnostic; memory bound is then the result size |
| `Alembic` autogenerate | diffs `DeclarativeBase` metadata against `SaInspector`; detects added/removed tables, columns, nullable changes, indexes, unique/FK constraints; `compare_type` off by default; never emits data migrations; output is deterministic (sorted by dependency then name) |
| `Alembic` on non-transactional-DDL dialects (MySQL, Oracle) | no atomic upgrade: `transaction_per_migration` per step; failed step leaves `alembic_version` at the previous revision and reports `ERR_SQL_ALCHEMY_MIGRATION_FAILED` with the step index |
| Two Alembic heads | `upgrade head` refuses (`ERR_SQL_ALCHEMY_ALEMBIC_REVISION`); `merge` required |

## 7.4 Performance & determinism notes

- Statement cache hit rate is exposed by `SaEngine.cache_info()` (hits/misses/size); a `SaTypeDecorator` with `cache_ok == false` disables caching for statements using it (and logs once).
- `Session.flush` batches INSERTs of the same mapper with `executemany`/`insertmanyvalues` and UPDATEs by primary key set; order is deterministic (mapper dependency order, then insertion order), so lock acquisition order is stable across runs, minimising deadlocks.
- No floating-point transformation is applied to values: `SaNumeric(asdecimal=true)` returns `$std::decimal::Decimal` with the declared scale; `SaFloat` round-trips IEEE-754 exactly.

## 7.5 Migration table (upstream -> Vetra)

| SQLAlchemy 2.x | C++ | Java | Python | Rust | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `create_engine`, pool | `soci::connection_pool` | `HikariDataSource` | `create_engine`, `QueuePool` | `sqlx::Pool`, `r2d2` | `sa_create_engine`, `SaPoolKind` |
| Core expression | `sqlpp11` | jOOQ DSL | `select()`, `func`, `over()` | `sea_query`, `diesel::dsl` | `sa_select`, `sa_func`, `SaWindow` |
| Declarative ORM | `ODB` | JPA `@Entity` | `DeclarativeBase`, `Mapped` | `SeaORM entity`, `diesel table!` | `DeclarativeBase`, `Mapped[T]`, `mapped_column` |
| Unit of work | none | `EntityManager`, flush modes | `Session` | explicit repository | `SaSession` |
| Loading strategies | none | `FetchType`, `@EntityGraph` | `selectinload`, `joinedload` | explicit joins | `SaLoaderOption` family |
| Inheritance | ODB inheritance | `@Inheritance` | single/joined/concrete table | none | `SaInheritance`, `SaMapperArgs` |
| Optimistic lock | none | `@Version` | `version_id_col` | none | `SaMapperArgs.version_id_col` |
| Async | none | Hibernate Reactive | `AsyncSession`, `AsyncEngine` | `sqlx` (async only) | `AsyncSaSession`, `AsyncSaEngine` |
| Migrations | none | Flyway, Liquibase | Alembic | `diesel_migrations`, `sea-orm-migration` | `AlembicCommand`, `AlembicOp` |
| Not provided | `Session.query()` legacy Query API (use `sa_select` + `Session.execute`); `ext.automap`/`ext.declarative` legacy base classes; `greenlet`-based implicit IO (Vetra uses explicit `await`); string SQL fragments without `sa_text`; `bake` extension | | | | |

## 7.6 Test & benchmark guidance

```vetra
$test: "sqlalchemy_error_codes_are_absolute" {
    assert_eq(SqlAlchemyError::ERR_SQL_ALCHEMY_NO_RESULT_FOUND as u16, 8050u16);
    assert_eq(SqlAlchemyError::ERR_SQL_ALCHEMY_MISSING_GREENLET as u16, 8055u16);
    assert_eq(SqlAlchemyError::ERR_SQL_ALCHEMY_MIGRATION_FAILED as u16, 8069u16);
}

$test: "select_ast_compiles_per_dialect" {
    $var: SaSelect q <- sa_select(["User"]).options([selectinload("orders"), raiseload("*")]).limit(10u64);
    $var: str pg <- q.compile(Some(SaDialectKind::PostgreSQL));
    $var: str ms <- q.compile(Some(SaDialectKind::MSSQL));
    assert_true(pg.contains("LIMIT 10"));
    assert_true(ms.contains("TOP") || ms.contains("FETCH FIRST 10"));
}

$test: "in_clause_with_empty_list_is_always_false" {
    $var: SaSelect q <- sa_select([sa_column("id", None)]).select_from(sa_table("t", ["id"])).where(sa_column("id", None).in_([]));
    assert_true(q.compile(Some(SaDialectKind::SQLite)).contains("1 != 1"));
}

$test: "distinct_on_is_rejected_on_mysql" {
    $var: SaSelect q <- sa_select([sa_column("a", None)]).distinct_on([sa_column("a", None)]);
    assert_eq(q.compile_checked(Some(SaDialectKind::MySQL)).unwrap_err(), SqlAlchemyError::ERR_SQL_ALCHEMY_COMPILE);
}

$bench: "sqlalchemy_core_compiled_cache_hit"(iterations: 100000, warmup: 1000) {
    $var: SaSelect s <- sa_select(["Account"]).limit(1u64);
    black_box(s.compile(Some(SaDialectKind::PostgreSQL)));   # second and later calls are structural cache hits
}

$bench: "session_flush_10k_inserts"(iterations: 5, warmup: 1) {
    # AsyncSaSession.add_all(10_000 mapped instances); flush -> insertmanyvalues pages of 1000; report rows/s
    black_box(0u64);
}
```

Fuzz/property tests: statement-AST round trip (`compile` of random well-typed ASTs must never produce SQL that the dialect-specific grammar fixture rejects); unit-of-work property test (any DAG of mapped objects flushes in an order satisfying every FK, or raises `ERR_SQL_ALCHEMY_CIRCULAR_DEPENDENCY`).

## 7.7 Cross-links

[`std-db-library.md`](std-db-library.md) (drivers, PEP 249 errors, pool FSM), [`std-db-orm-library.md`](std-db-orm-library.md) (lightweight ORMs), [`std-dataframe-library.md`](std-dataframe-library.md) (`read_sql`), [`database-engine.md`](../../engines/database-engine.md), [`std-errors-and-exceptions-library.md`](../core/std-errors-and-exceptions-library.md) section 13.
