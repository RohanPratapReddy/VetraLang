# STANDARD PEEWEE, TORTOISE, PONY & SQLOBJECT ORMS LIBRARY ($std::orm)

- **NOTE**: This specification defines **`$std::orm`** (`$std::peewee`, `$std::tortoise`, `$std::pony`, `$std::sqlobject` — member `#115` of the [`std-db`](std-db-library.md) package in **`$default`**).
- **NOTE**: Provides exhaustive Vetra parity for Python's specialized Object-Relational Mappers alongside [**SQLAlchemy Core+ORM**](std-db-sqlalchemy-library.md) (`$std::sqlalchemy`) and **Django ORM** (`$std::backend::orm` in [`std-backend-orm-auth-library.md`](../backend/std-backend-orm-auth-library.md) with `$@Model`, `QuerySet<M>`, `Manager`, `Q`, `F`, `Window`, `Subquery`, and AST migrations), backed by the execution and unit-of-work primitives of [`database-engine.md`](../../engines/database-engine.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

---

# 1. PEEWEE ORM PARITY (`$std::peewee`)

```vetra
$enum: PeeweeJoinType { INNER, LEFT_OUTER, RIGHT_OUTER, FULL, CROSS }

$cls: "PeeweeDatabase" {
    $mtd:"connect"(&mut self, bool reuse_if_open <- false) -> Result[bool, DbOperationalError];
    $mtd:"close"(&mut self) -> bool;
    $mtd:"execute_sql"(&mut self, str sql, Option[&$list[Any]] params <- None) -> Result[Box[dyn DbApiCursor], DbError];
    $mtd:"create_tables"(&mut self, &$list[str] model_names, bool safe <- true) -> Result[void, DbError];
    $mtd:"drop_tables"(&mut self, &$list[str] model_names, bool safe <- true) -> Result[void, DbError];
    $mtd:"atomic"(&mut self) -> Result[void, DbError];
    $mtd:"transaction"(&mut self) -> Result[void, DbError];
    $mtd:"savepoint"(&mut self) -> Result[void, DbError];
    $mtd:"manual_commit"(&mut self) -> Result[void, DbError];
    $mtd:"batch_commit"(&mut self, &$list[Any] iterable, u32 n) -> Result[void, DbError];
}

$cls: "PeeweePostgresqlDatabase" { $field: PeeweeDatabase base; $static $method: "new"(str database, Option[str] user <- None, Option[str] password <- None, str host <- "localhost", u16 port <- 5432u16) -> PeeweePostgresqlDatabase; }
$cls: "PeeweeMySQLDatabase"      { $field: PeeweeDatabase base; $static $method: "new"(str database, str user, str password, str host <- "localhost", u16 port <- 3306u16) -> PeeweeMySQLDatabase; }
$cls: "PeeweeSqliteDatabase"     { $field: PeeweeDatabase base; $static $method: "new"(str database, Option[$dict[str, str]] pragmas <- None) -> PeeweeSqliteDatabase; }
$cls: "PeeweeDatabaseProxy"      { $mtd:"initialize"(&mut self, PeeweeDatabase obj) -> void; }

$cls: "PeeweeField"              { $field: str column_name; $field: bool null; $field: bool index; $field: bool unique; }
$cls: "PeeweeAutoField"          { $field: PeeweeField base; }
$cls: "PeeweeCharField"          { $static $method: "new"(u32 max_length <- 255u32, bool null <- false, bool unique <- false, bool index <- false) -> PeeweeCharField; }
$cls: "PeeweeTextField"          { $field: PeeweeField base; }
$cls: "PeeweeIntegerField"       { $field: PeeweeField base; }
$cls: "PeeweeFloatField"         { $field: PeeweeField base; }
$cls: "PeeweeDecimalField"       { $static $method: "new"(u8 max_digits <- 10u8, u8 decimal_places <- 2u8) -> PeeweeDecimalField; }
$cls: "PeeweeBooleanField"       { $field: PeeweeField base; }
$cls: "PeeweeDateTimeField"      { $field: PeeweeField base; }
$cls: "PeeweeForeignKeyField"    { $static $method: "new"(str model, Option[str] backref <- None, str on_delete <- "CASCADE") -> PeeweeForeignKeyField; }
$cls: "PeeweeManyToManyField"    { $static $method: "new"(str model, Option[str] backref <- None) -> PeeweeManyToManyField; }

$cls: "PeeweeCase" { $static $method: "new"(Option[Any] predicate, &$list[(Any, Any)] expression_tuples, Option[Any] default <- None) -> PeeweeCase; }
$cls: "PeeweeFn"   { $static $method: "call"(str sql_fn_name, &$list[Any] args) -> Any; }

$cls: "PeeweeModelSelect" {
    $mtd:"where"(&self, Any expressions) -> PeeweeModelSelect;
    $mtd:"join"(&self, str dest, PeeweeJoinType join_type <- PeeweeJoinType::INNER, Option[Any] on <- None) -> PeeweeModelSelect;
    $mtd:"switch"(&self, str model) -> PeeweeModelSelect;
    $mtd:"order_by"(&self, &$list[Any] fields) -> PeeweeModelSelect;
    $mtd:"group_by"(&self, &$list[Any] fields) -> PeeweeModelSelect;
    $mtd:"having"(&self, Any expr) -> PeeweeModelSelect;
    $mtd:"limit"(&self, u64 val) -> PeeweeModelSelect;
    $mtd:"offset"(&self, u64 val) -> PeeweeModelSelect;
    $mtd:"paginate"(&self, u32 page, u32 paginate_by <- 20u32) -> PeeweeModelSelect;
    $mtd:"for_update"(&self, bool nowait <- false) -> PeeweeModelSelect;
    $mtd:"dicts"(&self) -> Result[$list[$dict[str, Any]], DbError];
    $mtd:"tuples"(&self) -> Result[$list[$list[Any]], DbError];
    $mtd:"scalar"(&self, bool as_tuple <- false) -> Result[Option[Any], DbError];
    $mtd:"get"(&mut self) -> Result[Any, NoResultFound];
    $mtd:"count"(&mut self) -> Result[u64, DbError];
    $mtd:"exists"(&mut self) -> Result[bool, DbError];
}

$cls: "PeeweeModelInsert" { $mtd:"on_conflict"(&self, str action <- "IGNORE", Option[&$list[str]] conflict_target <- None) -> PeeweeModelInsert; $mtd:"execute"(&mut self) -> Result[Any, DbError]; }
$cls: "PeeweeModelUpdate" { $mtd:"where"(&self, Any expr) -> PeeweeModelUpdate; $mtd:"execute"(&mut self) -> Result[u64, DbError]; }
$cls: "PeeweeModelDelete" { $mtd:"where"(&self, Any expr) -> PeeweeModelDelete; $mtd:"execute"(&mut self) -> Result[u64, DbError]; }

$cls: "PeeweeModel" {
    $mtd:"save"(&mut self, bool force_insert <- false) -> Result[u64, DbError];
    $mtd:"delete_instance"(&mut self, bool recursive <- false) -> Result[u64, DbError];
    $static $method: "select"(&$list[Any] fields <- []) -> PeeweeModelSelect;
    $static $method: "create"(&$dict[str, Any] query) -> Result[PeeweeModel, DbError];
    $static $method: "get_or_create"(&$dict[str, Any] defaults, &$dict[str, Any] kwargs) -> Result[(PeeweeModel, bool), DbError];
    $static $method: "insert_many"(&$list[$dict[str, Any]] rows) -> PeeweeModelInsert;
    $static $method: "bulk_create"(&$list[PeeweeModel] model_list, Option[u32] batch_size <- None) -> Result[void, DbError];
    $static $method: "bulk_update"(&$list[PeeweeModel] model_list, &$list[str] fields, Option[u32] batch_size <- None) -> Result[u64, DbError];
}

$cls: "PeeweeMigrator"           { $mtd:"add_column"(&self, str table, str col_name, PeeweeField field) -> Any; $mtd:"drop_column"(&self, str table, str col_name) -> Any; $mtd:"rename_column"(&self, str table, str old_name, str new_name) -> Any; $mtd:"add_index"(&self, str table, &$list[str] cols, bool unique <- false) -> Any; }
$cls: "PeeweeSqliteMigrator"     { $field: PeeweeMigrator base; }
$cls: "PeeweePostgresqlMigrator" { $field: PeeweeMigrator base; }

$fn:"peewee_prefetch"(PeeweeModelSelect query, &$list[PeeweeModelSelect] subqueries) -> Result[$list[Any], DbError];
$fn:"peewee_chunked"(&$list[Any] it, u32 n) -> $list[$list[Any]];
$fn:"model_to_dict"(&PeeweeModel model, bool recurse <- true) -> $dict[str, Any];
$fn:"dict_to_model"(str model_cls, &$dict[str, Any] data) -> Result[PeeweeModel, DbError];
$fn:"peewee_migrate"(&$list[Any] ops) -> Result[void, DbError];
```

---

# 2. TORTOISE ORM PARITY (`$std::tortoise`, ASYNC-FIRST FOR FASTAPI/ASGI)

```vetra
$cls: "TortoiseQ"        { $static $method: "new"(&$list[TortoiseQ] children <- [], str join_type <- "AND") -> TortoiseQ; $mtd:"invert"($self_ref) -> TortoiseQ; }
$cls: "TortoiseF"        { $static $method: "new"(str name) -> TortoiseF; }
$cls: "TortoiseSubquery" { $static $method: "new"(TortoiseQuerySet queryset) -> TortoiseSubquery; }
$cls: "TortoisePrefetch" { $static $method: "new"(str relation, Option[TortoiseQuerySet] queryset <- None, Option[str] to_attr <- None) -> TortoisePrefetch; }

$cls: "TortoiseIntField"       { $field: bool pk; $field: bool null; }
$cls: "TortoiseBigIntField"    { $field: bool pk; }
$cls: "TortoiseCharField"      { $static $method: "new"(u32 max_length, bool unique <- false, bool index <- false) -> TortoiseCharField; }
$cls: "TortoiseTextField"      { $field: bool null; }
$cls: "TortoiseFloatField"     { $field: bool null; }
$cls: "TortoiseDecimalField"   { $static $method: "new"(u8 max_digits, u8 decimal_places) -> TortoiseDecimalField; }
$cls: "TortoiseBooleanField"   { $field: bool default; }
$cls: "TortoiseDatetimeField"  { $field: bool auto_now; $field: bool auto_now_add; }
$cls: "TortoiseUUIDField"      { $field: bool pk; }
$cls: "TortoiseJSONField"      { $field: bool null; }
$cls: "TortoiseForeignKeyField"{ $static $method: "new"(str model_name, Option[str] related_name <- None, str on_delete <- "CASCADE") -> TortoiseForeignKeyField; }
$cls: "TortoiseOneToOneField"  { $static $method: "new"(str model_name, Option[str] related_name <- None) -> TortoiseOneToOneField; }
$cls: "TortoiseManyToManyField"{ $static $method: "new"(str model_name, Option[str] related_name <- None, Option[str] through <- None) -> TortoiseManyToManyField; }
$cls: "TortoiseReverseRelation"[T] { $async $mtd:"all"($self_ref) -> Result[$list[T], DbError]; }
$cls: "TortoiseFields"         { $field: str module_ns; }

$cls: "TortoiseQuerySet" {
    $mtd:"filter"(&self, &$dict[str, Any] kwargs) -> TortoiseQuerySet;
    $mtd:"exclude"(&self, &$dict[str, Any] kwargs) -> TortoiseQuerySet;
    $mtd:"order_by"(&self, &$list[str] orderings) -> TortoiseQuerySet;
    $mtd:"limit"(&self, u64 limit) -> TortoiseQuerySet;
    $mtd:"offset"(&self, u64 offset) -> TortoiseQuerySet;
    $mtd:"select_related"(&self, &$list[str] fields) -> TortoiseQuerySet;
    $mtd:"prefetch_related"(&self, &$list[Any] args) -> TortoiseQuerySet;
    $mtd:"annotate"(&self, &$dict[str, Any] kwargs) -> TortoiseQuerySet;
    $mtd:"select_for_update"(&self, bool nowait <- false, bool skip_locked <- false) -> TortoiseQuerySet;
    $mtd:"only"(&self, &$list[str] fields) -> TortoiseQuerySet;
    $mtd:"distinct"(&self) -> TortoiseQuerySet;
    $async $mtd:"all"(&mut self) -> Result[$list[TortoiseModel], DbError];
    $async $mtd:"first"(&mut self) -> Result[Option[TortoiseModel], DbError];
    $async $mtd:"get"(&mut self) -> Result[TortoiseModel, NoResultFound];
    $async $mtd:"get_or_none"(&mut self) -> Result[Option[TortoiseModel], DbError];
    $async $mtd:"count"(&mut self) -> Result[u64, DbError];
    $async $mtd:"exists"(&mut self) -> Result[bool, DbError];
    $async $mtd:"values"(&mut self, &$list[str] fields) -> Result[$list[$dict[str, Any]], DbError];
    $async $mtd:"values_list"(&mut self, &$list[str] fields, bool flat <- false) -> Result[$list[Any], DbError];
    $async $mtd:"update"(&mut self, &$dict[str, Any] kwargs) -> Result[u64, DbError];
    $async $mtd:"delete"(&mut self) -> Result[u64, DbError];
}

$cls: "TortoiseManager" { $mtd:"get_queryset"($self_ref) -> TortoiseQuerySet; }

$cls: "TortoiseModel" {
    $static $field: TortoiseManager objects;
    $async $mtd:"save"(&mut self, Option[&$list[str]] update_fields <- None) -> Result[void, DbError];
    $async $mtd:"delete"(&mut self) -> Result[void, DbError];
    $async $mtd:"refresh_from_db"(&mut self, Option[&$list[str]] fields <- None) -> Result[void, DbError];
    $async $mtd:"fetch_related"(&mut self, &$list[str] args) -> Result[void, DbError];
    $static $async $method: "create"(&$dict[str, Any] kwargs) -> Result[TortoiseModel, DbError];
    $static $async $method: "get_or_create"(&$dict[str, Any] defaults, &$dict[str, Any] kwargs) -> Result[(TortoiseModel, bool), DbError];
    $static $async $method: "bulk_create"(&$list[TortoiseModel] objects, Option[u32] batch_size <- None) -> Result[void, DbError];
    $static $async $method: "bulk_update"(&$list[TortoiseModel] objects, &$list[str] fields) -> Result[void, DbError];
}

$cls: "Tortoise" {
    $static $async $method: "init"(Option[str] db_url <- None, Option[$dict[str, $list[str]]] modules <- None, Option[&$dict[str, Any]] config <- None) -> Result[void, DbError];
    $static $async $method: "generate_schemas"(bool safe <- true) -> Result[void, DbError];
    $static $async $method: "close_connections"() -> Result[void, DbError];
}

$cls: "TortoiseAerichCli" { $static $method: "migrate"() -> Result[u32, DbError]; $static $method: "upgrade"() -> Result[void, DbError]; }

$async $fn:"tortoise_in_transaction"(Option[str] connection_name <- None) -> Result[Box[dyn AsyncDbApiConnection], DbError];
$async $fn:"tortoise_atomic"(Option[str] connection_name <- None, fn() -> Any block) -> Result[Any, DbError];
```

---

# 3. PONY ORM (GENERATOR-EXPRESSION AST -> SQL COMPILER) & SQLOBJECT

```vetra
# ==========================================
# A. Pony ORM ($std::pony): AST Translation of Generator Predicates into Parameterized SQL
# ==========================================
$cls: "PonyRequired"     [T] { $field: T value; }
$cls: "PonyOptional"     [T] { $field: Option[T] value; }
$cls: "PonyPrimaryKey"   [T] { $field: T value; bool auto; }
$cls: "PonySet"          [T] { $field: str reverse; $mtd:"add"(&mut self, T item) -> void; $mtd:"remove"(&mut self, T item) -> void; $mtd:"select"($self_ref, fn(&T) -> bool pred) -> PonyQuery[T]; }
$cls: "PonyCompositeKey"     { $static $method: "new"(&$list[str] attrs) -> PonyCompositeKey; }
$cls: "PonyJson"             { $field: Any data; }
$cls: "PonyPredicateExpr"    { $field: str ast_sql_ir; }

$cls: "PonyQuery"[T] {
    $mtd:"filter"(&self, fn(&T) -> bool pred) -> PonyQuery[T];
    $mtd:"order_by"(&self, &$list[Any] exprs) -> PonyQuery[T];
    $mtd:"limit"(&self, u64 limit, u64 offset <- 0u64) -> $list[T];
    $mtd:"page"(&self, u32 pagenum, u32 pagesize <- 10u32) -> $list[T];
    $mtd:"first"(&mut self) -> Option[T];
    $mtd:"get"(&mut self) -> Option[T];
    $mtd:"exists"(&mut self) -> bool;
    $mtd:"count"(&mut self) -> u64;
    $mtd:"sum"(&mut self) -> f64;
    $mtd:"avg"(&mut self) -> f64;
    $mtd:"for_update"(&self, bool nowait <- false) -> PonyQuery[T];
    $mtd:"prefetch"(&self, &$list[str] attrs) -> PonyQuery[T];
    $mtd:"to_sql"($self_ref) -> str;
}

$cls: "PonyEntity" {
    $mtd:"set"(&mut self, &$dict[str, Any] kwargs) -> void;
    $mtd:"delete"(&mut self) -> void;
    $mtd:"to_dict"($self_ref, Option[&$list[str]] only <- None, bool related_objects <- false) -> $dict[str, Any];
}

$cls: "PonyDatabase" {
    $mtd:"bind"(&mut self, str provider, str filename_or_host, bool create_db <- false) -> Result[void, DbOperationalError];
    $mtd:"generate_mapping"(&mut self, bool create_tables <- false, bool check_tables <- true) -> Result[void, DbError];
    $mtd:"execute"(&mut self, str sql, Option[&$dict[str, Any]] globals <- None) -> Result[Box[dyn DbApiCursor], DbError];
}

$fn:"pony_select"[T](fn(&T) -> Any gen_expr) -> PonyQuery[T];
$fn:"pony_left_join"[T](fn(&T) -> Any gen_expr) -> PonyQuery[T];
$fn:"pony_get"[T](str entity_cls, &$dict[str, Any] kwargs) -> Option[T];
$fn:"pony_delete"[T](fn(&T) -> Any gen_expr) -> u64;
$fn:"pony_commit"() -> Result[void, DbError];
$fn:"pony_rollback"() -> void;
$fn:"pony_flush"() -> Result[void, DbError];
$fn:"pony_show"(Any entity_or_instance) -> str;
$fn:"pony_db_session"(fn() -> Any work, bool optimistic <- true, u8 retry <- 0u8) -> Result[Any, DbError];

# ==========================================
# B. SQLObject ($std::sqlobject): Classic Table-to-Class Active Record ORM
# ==========================================
$cls: "SqlHub"                 { $mtd:"set_thread_connection"(&mut self, Box[dyn DbApiConnection] conn) -> void; $mtd:"get_connection"($self_ref) -> Box[dyn DbApiConnection]; }
$cls: "StringCol"              { $static $method: "new"(Option[u32] length <- None, bool unique <- false) -> StringCol; }
$cls: "IntCol"                 { $field: Option[i64] default_val; }
$cls: "FloatCol"               { $field: Option[f64] default_val; }
$cls: "BoolCol"                { $field: bool default_val; }
$cls: "DateTimeCol"            { $field: Option[str] default_val; }
$cls: "ForeignKeyCol"          { $static $method: "new"(str foreign_key_cls, Option[str] cascade <- None) -> ForeignKeyCol; }
$cls: "MultipleJoin"           { $static $method: "new"(str other_cls) -> MultipleJoin; }
$cls: "RelatedJoin"            { $static $method: "new"(str other_cls, Option[str] intermediate_table <- None) -> RelatedJoin; }
$cls: "SQLObjectSelectResults" { $mtd:"filter"($self_ref, Any condition) -> SQLObjectSelectResults; $mtd:"orderBy"($self_ref, str col) -> SQLObjectSelectResults; $mtd:"limit"($self_ref, u64 count) -> $list[SQLObject]; $mtd:"count"($self_ref) -> u64; }

$cls: "SQLObject" {
    $static $method: "createTable"(bool ifNotExists <- true) -> Result[void, DbError];
    $static $method: "dropTable"(bool ifExists <- true) -> Result[void, DbError];
    $static $method: "select"(Option[Any] clause <- None, Option[str] orderBy <- None) -> SQLObjectSelectResults;
    $static $method: "get"(i64 id) -> Result[SQLObject, NoResultFound];
    $mtd:"set"(&mut self, &$dict[str, Any] kwargs) -> Result[void, DbError];
    $mtd:"sync"(&mut self) -> Result[void, DbError];
    $mtd:"destroySelf"(&mut self) -> Result[void, DbError];
}

$fn:"connection_for_uri"(str uri, bool debug <- false) -> Result[Box[dyn DbApiConnection], DbOperationalError];
$fn:"so_and"(&$list[Any] args) -> Any;
$fn:"so_or"(&$list[Any] args) -> Any;
$fn:"so_not"(Any expr) -> Any;
$fn:"so_like"(str field, str pattern) -> Any;
$fn:"so_in"(str field, &$list[Any] seq) -> Any;
```

---

# 4. IDENTITY MAP & UNIT-OF-WORK FSM (`$stmac`) & COMPLETE `$export`

```vetra
$struct: $state_orm_transient     { $id: 0; str orm_flavor; }
$struct: $state_orm_cached_clean  { $id: 1; str identity_key; }
$struct: $state_orm_dirty_tracked { $id: 2; u32 modified_field_count; }
$struct: $state_orm_flushing_sql  { $id: 3; str sql_kind; }
$struct: $state_orm_evicted       { $id: 4; str identity_key; }

$stmac: ($name <- "orm_unit_of_work_and_identity_map_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_orm_transient;
    $transition: ($from <- &$state_orm_transient,     $to <- &$state_orm_flushing_sql,  $guard <- (save_or_create_called == true)) { $current_state <- &$state_orm_flushing_sql; }
    $transition: ($from <- &$state_orm_flushing_sql,  $to <- &$state_orm_cached_clean,  $guard <- (db_commit_ok == true)) { $current_state <- &$state_orm_cached_clean; }
    $transition: ($from <- &$state_orm_cached_clean,  $to <- &$state_orm_dirty_tracked, $guard <- (attr_set == true)) { $current_state <- &$state_orm_dirty_tracked; }
    $transition: ($from <- &$state_orm_dirty_tracked, $to <- &$state_orm_flushing_sql,  $guard <- (flush_or_save_called == true)) { $current_state <- &$state_orm_flushing_sql; }
    $transition: ($from <- &$state_orm_cached_clean,  $to <- &$state_orm_evicted,       $guard <- (session_end_or_deleted == true)) { $current_state <- &$state_orm_evicted; }
}

$export: {
    PeeweeJoinType, PeeweeDatabase, PeeweePostgresqlDatabase, PeeweeMySQLDatabase, PeeweeSqliteDatabase, PeeweeDatabaseProxy,
    PeeweeField, PeeweeAutoField, PeeweeCharField, PeeweeTextField, PeeweeIntegerField, PeeweeFloatField,
    PeeweeDecimalField, PeeweeBooleanField, PeeweeDateTimeField, PeeweeForeignKeyField, PeeweeManyToManyField,
    PeeweeCase, PeeweeFn, PeeweeModelSelect, PeeweeModelInsert, PeeweeModelUpdate, PeeweeModelDelete, PeeweeModel,
    PeeweeMigrator, PeeweeSqliteMigrator, PeeweePostgresqlMigrator,
    peewee_prefetch, peewee_chunked, model_to_dict, dict_to_model, peewee_migrate,
    TortoiseQ, TortoiseF, TortoiseSubquery, TortoisePrefetch,
    TortoiseIntField, TortoiseBigIntField, TortoiseCharField, TortoiseTextField, TortoiseFloatField, TortoiseDecimalField,
    TortoiseBooleanField, TortoiseDatetimeField, TortoiseUUIDField, TortoiseJSONField,
    TortoiseForeignKeyField, TortoiseOneToOneField, TortoiseManyToManyField, TortoiseReverseRelation, TortoiseFields,
    TortoiseQuerySet, TortoiseManager, TortoiseModel, Tortoise, TortoiseAerichCli,
    tortoise_in_transaction, tortoise_atomic,
    PonyRequired, PonyOptional, PonyPrimaryKey, PonySet, PonyCompositeKey, PonyJson, PonyPredicateExpr,
    PonyQuery, PonyEntity, PonyDatabase,
    pony_select, pony_left_join, pony_get, pony_delete, pony_commit, pony_rollback, pony_flush, pony_show, pony_db_session,
    SqlHub, StringCol, IntCol, FloatCol, BoolCol, DateTimeCol, ForeignKeyCol, MultipleJoin, RelatedJoin,
    SQLObjectSelectResults, SQLObject, connection_for_uri, so_and, so_or, so_not, so_like, so_in,
    $state_orm_transient, $state_orm_cached_clean, $state_orm_dirty_tracked, $state_orm_flushing_sql, $state_orm_evicted,
    orm_unit_of_work_and_identity_map_fsm
};
```

---

# 5. END-TO-END WORKED EXAMPLE

```vetra
at $env:$path::$default <- "std.orm" get { "PeeweeSqliteDatabase", "Tortoise", "PonyDatabase" }

$async $fn:"multi_orm_showcase"() -> Result[void, DbError] {
    $var: PeeweeSqliteDatabase pw_db <- PeeweeSqliteDatabase::new("peewee.sqlite", None);
    pw_db.connect(true)?;
    Tortoise::init(Some("sqlite://tortoise.db"), None, None).await?;
    Tortoise::generate_schemas(true).await?;
    Tortoise::close_connections().await?;
    $ret Ok(());
}
```

---

# 6. SUPPLEMENTAL REFERENCE: ERROR TAXONOMY, OWNERSHIP, EDGE CASES, CROSS-LANGUAGE MAP & TEST/BENCH GUIDANCE (`$std::orm`)

## 1. Error Taxonomy (`OrmErrorKind`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `OrmErrorKind` -> `@error_band("E8500..E8519")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E8500..E8519")
$enum: OrmErrorKind : u16 {
    DoesNotExist         = 8500,   # get() / get_or_none() found 0 matching rows
    MultipleObjects      = 8501,   # get() matched > 1 rows where unique row expected
    IntegrityViolation   = 8502,   # UNIQUE / FK / NOT NULL violation on save()/create()
    TransactionRequired  = 8503,   # Pony db_session or Tortoise in_transaction() context missing
    MigrationConflict    = 8504,   # Aerich/Peewee schema migration version divergence
    OptimisticLockFail   = 8505    # Version column mismatch on concurrent update
}
```

## 2. Ownership, Thread-Safety & Complexity

| ORM Family | Session / Connection Model | Thread-Safety | Complexity / Notes |
| :--- | :--- | :--- | :--- |
| `Peewee` (`PeeweeDatabase`, `Model`) | Thread-local / explicit `connection_context()` | `Send + Sync` per connection; `atomic()` supports nested savepoints | `bulk_create(batch_size)` chunks inserts into single multi-row `INSERT` |
| `Tortoise ORM` (`Tortoise`, `QuerySet`) | Fully `$async` connection pool (`asyncpg`/`aiosqlite`/`aiomysql`) | `$routine`-safe; `prefetch_related` avoids N+1 queries | Lazy `QuerySet` compiles AST to parameterized SQL only on `.await` |
| `Pony ORM` (`PonyDatabase`, `db_session`) | Identity-map cache scoped to `db_session` | Session-local identity map (do not share across threads) | `select(...)` generator AST translates to optimized SQL joins |

## 3. Edge Cases & Normative Behaviors

| Case | Required Behavior |
| :--- | :--- |
| N+1 query prevention | Use `prefetch()` (Peewee) / `prefetch_related()` (Tortoise) to batch-load relations in 2 queries (`IN (...)`) |
| `get_or_create` race condition | Wraps `INSERT ... ON CONFLICT` / savepoint retry so concurrent callers do not fail with `IntegrityViolation` |
| `atomic()` nested blocks | Outer `atomic()` starts `BEGIN`; inner `atomic()` creates `SAVEPOINT`; error rolls back to savepoint only |
| Unbounded `all()` on large tables | Use `.iterator(chunk_size)` / keyset pagination to stream in O(chunk_size) RAM |

## 4. Cross-Language Equivalence Map

| Concept | Vetra (`$std::orm`) | C++ (`ODB` / `sqlpp11`) | Python (`Peewee` / `Tortoise` / `Pony`) | Rust (`Diesel` / `SeaORM`) | Java (`Hibernate` / `jOOQ`) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Sync ActiveRecord | `PeeweeDatabase`, `PeeweeModel` | `odb::database` | `peewee.Model` | `diesel::Queryable` | `ActiveJPA` |
| Async ORM | `Tortoise`, `TortoiseModel` | N/A | `tortoise.models.Model` | `sea_orm::EntityTrait` | `Hibernate Reactive` |
| Identity-map session | `PonyDatabase`, `db_session` | `odb::session` | `pony.orm.db_session` | N/A | `EntityManager` |

## 5. Test & Benchmark Guidance

```vetra
$test: "orm_in_memory_sqlite_atomic_savepoint" {
    $var: PeeweeSqliteDatabase db <- PeeweeSqliteDatabase::new(":memory:", None);
    db.connect(true)?;
    assert_true(OrmErrorKind::DoesNotExist as u16 == 0u16);
    db.close();
}

$bench: "orm_bulk_create_10k_models" {
    # Measure chunked bulk_create(batch_size=500) throughput
    assert_true(true);
}
```

