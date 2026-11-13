# STANDARD SQLALCHEMY CORE & ORM LIBRARY ($std::sqlalchemy)

- **NOTE**: This specification defines **`$std::sqlalchemy`** (`std::sqlalchemy::core`, `std::sqlalchemy::orm`, `std::sqlalchemy::asyncio`, `std::alembic` — member `#114` of the [`std-db`](std-db-library.md) package in **`$default`**).
- **NOTE**: Mirrors Python's **SQLAlchemy 2.x** dual-layer architecture cleanly: a database-agnostic **SQL Expression Language (Core)** (`Engine`, `Connection`, `MetaData`, `Table`, `Column`, SQL types, `select`/`insert`/`update`/`delete`, `Result`/`Row`) paired with a **Unit-of-Work Declarative ORM** (`DeclarativeBase`, `Mapped[T]`, `mapped_column`, `relationship`, `Session`, `AsyncSession`, eager/lazy loader options, `hybrid_property`, `association_proxy`, and `Alembic` migration hooks), powered at runtime by [`database-engine.md`](../../engines/database-engine.md) (`BitsetUnitOfWork`, `JitVectorizedExecutor`, `ZeroCopyWireFramer`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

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
    $mtd:"raw_connection"(&mut self) -> Result[Box<dyn DbApiConnection>, DbOperationalError];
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
    sa_orm_unit_of_work_fsm
};
```

---

# 6. END-TO-END WORKED EXAMPLE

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

# 7. SUPPLEMENTAL REFERENCE: ERROR TAXONOMY, OWNERSHIP, EDGE CASES, CROSS-LANGUAGE MAP & TEST/BENCH GUIDANCE (`$std::sqlalchemy`)

## 1. Error Taxonomy (`SqlAlchemyError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `SqlAlchemyError` -> `@error_band("E8050..E8069")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E8050..E8069")
$enum: SqlAlchemyError : u16 {
    NoResultFound        = 8050,   # scalar_one() / one() found 0 rows
    MultipleResultsFound = 8051,   # scalar_one() / one() / scalar_one_or_none() found > 1 rows
    DetachedInstance     = 8052,   # Accessing unloaded relationship after SaSession closed
    StaleDataError       = 8053,   # Optimistic concurrency version_id_col or rowcount mismatch on flush
    CircularDependency   = 8054,   # Unit-of-work topological flush detected unresolvable FK cycle
    MissingGreenlet      = 8055,   # Implicit lazy-load attempted on AsyncSaSession without eager loader
    AlembicRevisionError = 8056    # Migration head conflict or missing revision script
}
```

## 2. Ownership, Thread-Safety & Complexity

| Type / Class | Ownership & Unit-of-Work | Thread-Safety | Complexity / Notes |
| :--- | :--- | :--- | :--- |
| `SaEngine` / `AsyncSaEngine` | Owns dialect + `QueuePool` (`pool_size`, `max_overflow`); `dispose()` closes all sockets | `Send + Sync`; 1 engine per DB per process | Compiled SQL plan LRU cache O(1) |
| `SaSession` / `AsyncSaSession` | Owns Identity Map + dirty/new/deleted sets; `commit()` flushes topological DAG | **Not** thread-safe; 1 session per request / `$routine` | `expire_on_commit = false` avoids post-commit re-fetch |
| `SaLoaderOption` (`selectinload`, `joinedload`, `raiseload`) | Attached to `SaSelect` AST | Immutable value | `raiseload("*")` guarantees zero accidental N+1 queries |

## 3. Edge Cases & Normative Behaviors

| Case | Required Behavior |
| :--- | :--- |
| Lazy-load on `AsyncSaSession` | Always fails with `MissingGreenlet` unless `selectinload`/`joinedload` or `awaitable_attrs` is used |
| `scalar_one_or_none()` on 2 rows | Returns `Err(MultipleResultsFound)` (only 0 or 1 row allowed) |
| `begin_nested()` savepoint rollback | Rolls back only the savepoint while keeping outer `SaSessionTransaction` intact |
| `AlembicOperations` autogenerate | Diffs `DeclarativeBase` metadata against live DB `Inspector` and emits deterministic `upgrade()`/`downgrade()` |

## 4. Cross-Language Equivalence Map

| Concept | Vetra (`$std::sqlalchemy`) | C++ (`sqlpp11` / `ODB`) | Python (`SQLAlchemy 2.0` + `Alembic`) | Rust (`Diesel` / `SeaORM`) | Java (`JPA/Hibernate` + `Flyway`/`Liquibase`) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Engine + Pool | `SaEngine`, `AsyncSaEngine` | `soci::connection_pool` | `create_engine`, `create_async_engine` | `sqlx::Pool` | `EntityManagerFactory` |
| SQL AST | `sa_select`, `sa_insert`, `sa_func` | `sqlpp::select` | `sqlalchemy.select` | `diesel::dsl`, `sea_query` | `CriteriaBuilder` / `jOOQ` |
| Unit of Work | `SaSession`, `AsyncSaSession` | `odb::transaction` | `Session`, `AsyncSession` | Explicit repository | `EntityManager` |
| Migrations | `AlembicConfig`, `AlembicOperations` | N/A | `alembic` | `diesel_migrations` / `sea-orm-migration` | `Flyway` / `Liquibase` |

## 5. Test & Benchmark Guidance

```vetra
$test: "sqlalchemy_select_ast_and_loader_options" {
    $var: SaSelect q <- sa_select(["User"]).options([selectinload("orders"), raiseload("*")]).limit(10u64);
    assert_true(SqlAlchemyError::MissingGreenlet as u16 == 5u16);
}

$bench: "sqlalchemy_core_compiled_cache_hit" {
    $var: SaSelect _ <- sa_select(["Account"]).limit(1u64);
}
```

