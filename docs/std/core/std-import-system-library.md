# IMPORT SYSTEM LIBRARY ($std::import_system)

- **NOTE**: Covers Python `importlib` (`.abc .machinery .util .metadata .resources .readers .simple`), `pkgutil`, `runpy`, `zipimport`, `modulefinder`, `venv`, `ensurepip`, and records `imp` as removed (public variables, functions, classes only).
- **NOTE**: Vetra links modules at build time (`$import`/`vpi.vtra`); this library covers the runtime side: dynamic loading of `.vtra`/VBC units and sealed bundles, package metadata, package data and isolated environments. File access is `ASYNC` (`$handle[Result[T, ImportError]]`); table/spec logic is `COMPUTE`.

## 1. Purpose and dependencies

Depends on `std-fs-library.md`, `std-file-archive-bundle-library.md` (zip/bundle sources, `zipimporter`), `std-sys-runtime-library.md` (module table `modules`, search path `path`, hooks `meta_path`, `path_hooks`, `path_importer_cache`), `std-os-services-library.md`, `std-lang-services-library.md` (compile to VBC), `std-hash-library.md`.

## 2. Python-to-Vetra mapping

St column: B built, S subset, T stub (`ERR_IMPORT_NOT_IMPLEMENTED`), O out of scope.

### 2.1 importlib (top level)

| Python | Vetra | St | Notes |
| :--- | :--- | :-: | :--- |
| `import_module(name, package)` | `import_module(str name, Option[str] package) -> $handle[Result[Module, ImportError]]` | B | relative names need `package` |
| `reload(module)` | `reload(&Module m) -> $handle[Result[Module, ImportError]]` | B | |
| `invalidate_caches()` | `invalidate_caches() -> void` | B | |
| `find_loader`, `__import__` | `import_name(str name, ...)` | S | `find_loader` is O (removed) |
| `abc`, `machinery`, `util`, `metadata`, `resources` | submodule namespaces below | B | |

### 2.2 importlib.util

| Python | Vetra | St | Notes |
| :--- | :--- | :-: | :--- |
| `find_spec(name, package)` | `find_spec(str name, Option[str] package) -> $handle[Result[Option[ModuleSpec], ImportError]]` | B | |
| `spec_from_file_location(name, location, loader, submodule_search_locations)` | `spec_from_file_location(str name, str location, Option[Loader] loader, Option[$list[str]] search) -> Option[ModuleSpec]` | B | |
| `spec_from_loader(name, loader, origin, is_package)` | `spec_from_loader(str name, Loader loader, Option[str] origin, Option[bool] is_package) -> Option[ModuleSpec]` | B | |
| `module_from_spec(spec)` | `module_from_spec(&ModuleSpec spec) -> Result[Module, ImportError]` | B | |
| `resolve_name(name, package)` | `resolve_name(str name, Option[str] package) -> Result[str, ImportError]` | B | `ERR_IMPORT_BAD_RELATIVE` |
| `source_hash(source_bytes)` | `source_hash(&[uint8] source) -> uint64` | B | |
| `cache_from_source(path, debug_override, optimization)` | `cache_from_source(str path, Option[str] optimization) -> str` | B | VBC cache path |
| `source_from_cache(path)` | `source_from_cache(str path) -> Result[str, ImportError]` | B | |
| `decode_source(source_bytes)` | `decode_source(&[uint8] b) -> Result[str, ImportError]` | B | UTF-8 |
| `MAGIC_NUMBER` | `VBC_MAGIC_NUMBER: [uint8; 4]` | B | |
| `LazyLoader` | `$cls LazyLoader` | B | `LazyLoader::factory(Loader) -> Fn`, `create_module`, `exec_module` |
| `set_package`, `set_loader`, `module_for_loader` | none | O | removed |

### 2.3 importlib.machinery

| Python | Vetra | St | Notes |
| :--- | :--- | :-: | :--- |
| `ModuleSpec` | `$struct ModuleSpec` | B | `name loader origin submodule_search_locations loader_state cached parent has_location` (`parent`, `has_location` methods) |
| `SOURCE_SUFFIXES`, `BYTECODE_SUFFIXES`, `EXTENSION_SUFFIXES`, `DEBUG_BYTECODE_SUFFIXES`, `OPTIMIZED_BYTECODE_SUFFIXES` | `SOURCE_SUFFIXES = [".vtra"]`, `BYTECODE_SUFFIXES = [".vbc"]`, `EXTENSION_SUFFIXES` (platform shared-object suffixes), others empty slices | B | |
| `all_suffixes()` | `all_suffixes() -> slice[str]` | B | |
| `BuiltinImporter` | `$cls BuiltinImporter` | B | `find_spec create_module exec_module is_package get_code get_source` (class-level, stateless) |
| `FrozenImporter` | `$cls SealedImporter` | S | modules embedded in the executable; same methods |
| `WindowsRegistryFinder` | none | O | Windows registry; decision: stub on Windows via `windows_services`, absent elsewhere |
| `PathFinder` | `$cls PathFinder` | B | `find_spec`, `invalidate_caches`, `find_distributions` |
| `FileFinder` | `$cls FileFinder` | B | `FileFinder::new(str path, loader_details...)`, `find_spec`, `invalidate_caches`, `path_hook(loader_details...)` |
| `SourceFileLoader` | `$cls SourceFileLoader` | B | `load_module`, `get_filename`, `get_data`, `get_code`, `get_source`, `is_package`, `path_stats`, `set_data`, `create_module`, `exec_module` |
| `SourcelessFileLoader` | `$cls BytecodeFileLoader` | B | same minus source |
| `ExtensionFileLoader` | `$cls NativeLoader` | S | loads shared objects through `native_ffi`; `create_module exec_module get_code get_source is_package` |
| `NamespaceLoader` | `$cls NamespaceLoader` | B | |
| `AppleFrameworkLoader` | none | O | platform specific |

### 2.4 importlib.abc

| Python | Vetra | St | Notes |
| :--- | :--- | :-: | :--- |
| `MetaPathFinder` | `$trait MetaPathFinder` | B | `find_spec(name, path, target)`, `invalidate_caches()` |
| `PathEntryFinder` | `$trait PathEntryFinder` | B | `find_spec`, `invalidate_caches` |
| `Loader` | `$trait Loader` | B | `create_module(&ModuleSpec)`, `exec_module(&mut Module)` |
| `ResourceLoader` | `$trait ResourceLoader` | B | `get_data(path)` |
| `InspectLoader` | `$trait InspectLoader` | B | `is_package get_code get_source source_to_code` |
| `ExecutionLoader` | `$trait ExecutionLoader` | B | `get_filename` |
| `FileLoader` | `$cls FileLoader` | B | `name path load_module get_filename get_data get_resource_reader` |
| `SourceLoader` | `$trait SourceLoader` | B | `path_mtime path_stats set_data get_source get_code` |
| `Traversable`, `TraversableResources`, `ResourceReader` | `$trait Traversable`, `$trait ResourceReader` | B | see 2.6 |
| `Finder` (removed) | none | O | |

### 2.5 importlib.metadata

| Python | Vetra | St | Notes |
| :--- | :--- | :-: | :--- |
| `distribution(name)` | `distribution(str name) -> Result[Distribution, ImportError]` | B | `ERR_IMPORT_PACKAGE_NOT_FOUND` |
| `distributions(**kw)` | `distributions(DistributionContext c) -> Iterator[Distribution]` | B | |
| `metadata(name)` | `metadata(str name) -> Result[PackageMetadata, ImportError]` | B | |
| `version(name)` | `version(str name) -> Result[str, ImportError]` | B | |
| `requires(name)` | `requires(str name) -> Result[Option[$list[str]], ImportError]` | B | |
| `files(name)` | `files(str name) -> Result[Option[$list[PackagePath]], ImportError]` | B | |
| `entry_points(**params)` | `entry_points(EntryPointFilter f) -> EntryPoints` | B | |
| `packages_distributions()` | `packages_distributions() -> map[str, $list[str]]` | B | |
| `Distribution` | `$cls Distribution` | B | `from_name(name)`, `discover(ctx)`, `at(path)`, `read_text(filename)`, `locate_file(path)`, attrs `metadata name version entry_points files requires origin` |
| `DistributionFinder`, `.Context` | `$trait DistributionFinder`, `$struct DistributionContext` | B | `find_distributions(ctx)`; ctx has `name`, `path` |
| `PathDistribution` | `$cls PathDistribution : Distribution` | B | |
| `MetadataPathFinder` | `$cls MetadataPathFinder` | B | |
| `EntryPoint` | `$struct EntryPoint` | B | `name value group`; `load() -> Result[Module, ImportError]`, `module`, `attr`, `extras`, `matches(...)` |
| `EntryPoints`, `SelectableGroups` | `$cls EntryPoints` | B | `names groups select(...) get(name)`; `SelectableGroups` is O (removed) |
| `PackagePath` | `$cls PackagePath` | B | `hash size dist`; `read_text() read_binary() locate()` |
| `FileHash` | `$struct FileHash` | B | `mode value` |
| `PackageMetadata` | `$trait PackageMetadata` | B | `get_all(name)`, `json() -> map[str, $list[str]]`, index and iteration by key |
| `PackageNotFoundError` | `ImportError::ERR_IMPORT_PACKAGE_NOT_FOUND` | B | |
| `Deprecated`, `Lookup`, `Prepared`, `FastPath`, `MetadataNotFound` | internal | O | |

### 2.6 importlib.resources

| Python | Vetra | St | Notes |
| :--- | :--- | :-: | :--- |
| `files(anchor)` | `files(str anchor) -> Result[Traversable, ImportError]` | B | |
| `as_file(traversable)` | `as_file(&Traversable t) -> $handle[Result[TempPath, ImportError]]` | B | context-managed temp copy |
| `open_text(package, resource, encoding, errors)` | `open_text(str package, str resource) -> $handle[Result[Reader, ImportError]]` | B | |
| `open_binary(package, resource)` | `open_binary(str package, str resource) -> $handle[Result[Reader, ImportError]]` | B | |
| `read_text(package, resource)` | `read_text(str package, str resource) -> $handle[Result[str, ImportError]]` | B | |
| `read_binary(package, resource)` | `read_binary(str package, str resource) -> $handle[Result[Vec[uint8], ImportError]]` | B | |
| `path(package, resource)` | `resource_path(str package, str resource) -> $handle[Result[TempPath, ImportError]]` | B | |
| `is_resource(package, name)` | `is_resource(str package, str name) -> $handle[Result[bool, ImportError]]` | B | |
| `contents(package)` | `contents(str package) -> $handle[Result[$list[str], ImportError]]` | B | |
| `Anchor`, `Package`, `Resource` | type aliases `Anchor`, `Package`, `Resource` = `str` | B | |
| `ResourceReader` | `$trait ResourceReader` | B | `open_resource resource_path is_resource contents` |
| `Traversable` | `$trait Traversable` | B | `iterdir() -> Iterator[Traversable]`, `read_bytes()`, `read_text()`, `is_dir()`, `is_file()`, `joinpath(...)`, `open(mode)`, `name` |
| `ResourceContainer`, `ResourceHandle`, `readers.*`, `simple.*` (`SimpleReader`, `ResourceHandle`, `ResourceContainer`, `TraversableReader`) | `FileReader`, `ZipReader`, `NamespaceReader`, `SimpleReader`, `ResourceHandle`, `ResourceContainer`, `TraversableReader` classes | S | implement `ResourceReader`/`Traversable` over dirs, bundles, namespaces |
| `ResourceWarning` constants | none | O | |

### 2.7 pkgutil

| Python | Vetra | St | Notes |
| :--- | :--- | :-: | :--- |
| `iter_modules(path, prefix)` | `iter_modules(Option[&[str]] path, str prefix) -> Iterator[ModuleInfo]` | B | |
| `walk_packages(path, prefix, onerror)` | `walk_packages(Option[&[str]] path, str prefix, Option[Fn[(str) -> void]] on_error) -> Iterator[ModuleInfo]` | B | |
| `extend_path(path, name)` | `extend_path(&mut $list[str] path, str name) -> void` | B | |
| `get_data(package, resource)` | `get_data(str package, str resource) -> $handle[Result[Option[Vec[uint8]], ImportError]]` | B | |
| `get_loader`, `find_loader` | `get_loader(str name) -> Result[Option[Loader], ImportError]` | S | `find_loader` O (removed) |
| `get_importer(path_item)` | `get_importer(str path_item) -> Option[PathEntryFinder]` | B | |
| `iter_importers(fullname)` | `iter_importers(str fullname) -> Iterator[MetaPathFinder]` | B | |
| `iter_importer_modules`, `iter_zipimport_modules` | same snake names | S | dispatch registry `register_importer_iter` |
| `resolve_name(name)` | `resolve_name_obj(str name) -> Result[Module, ImportError]` | B | `pkg.mod:attr` and dotted forms |
| `read_code(stream)` | `read_code(&mut Reader r) -> Result[Option[Code], ImportError]` | B | |
| `ModuleInfo` | `$struct ModuleInfo` | B | `module_finder name ispkg` |
| `ImpImporter`, `ImpLoader`, `get_loader`-legacy | none | O | removed |

### 2.8 runpy

| Python | Vetra | St | Notes |
| :--- | :--- | :-: | :--- |
| `run_module(mod_name, init_globals, run_name, alter_sys)` | `run_module(str name, Option[map[str, Value]] init, Option[str] run_name, bool alter_sys) -> $handle[Result[map[str, Value], ImportError]]` | B | |
| `run_path(path_name, init_globals, run_name)` | `run_path(str path, Option[map[str, Value]] init, Option[str] run_name) -> $handle[Result[map[str, Value], ImportError]]` | B | file, directory or bundle with an entry unit |

### 2.9 zipimport

| Python | Vetra | St | Notes |
| :--- | :--- | :-: | :--- |
| `zipimporter(archivepath)` | `$cls BundleImporter` (alias `ZipImporter`) | B | `new(str archive) -> Result[BundleImporter, ImportError]`; attrs `archive prefix`; methods `find_spec invalidate_caches create_module exec_module get_code get_data get_filename get_resource_reader get_source is_package load_module` |
| `ZipImportError` | `ImportError::ERR_IMPORT_BUNDLE` | B | |

### 2.10 modulefinder

| Python | Vetra | St | Notes |
| :--- | :--- | :-: | :--- |
| `ModuleFinder(path, debug, excludes, replace_paths)` | `$cls ModuleFinder` | B | `run_script(path) report() any_missing() any_missing_maybe() load_file(path) import_hook(...) find_module(name, path)`; attrs `modules badmodules` |
| `Module` | `$struct FoundModule` | B | `name file path globalnames starimports` |
| `AddPackagePath(pkg, path)`, `ReplacePackage(old, new)` | `add_package_path(str pkg, str path)`, `replace_package(str old, str new)` | B | |
| `packagePathMap`, `replacePackageMap` | `PACKAGE_PATH_MAP`, `REPLACE_PACKAGE_MAP` | B | module tables |
| `test()` | none | O | CLI |

### 2.11 venv

| Python | Vetra | St | Notes |
| :--- | :--- | :-: | :--- |
| `create(env_dir, system_site_packages, clear, symlinks, with_pip, prompt, upgrade_deps, scm_ignore_files)` | `create_env(str dir, EnvOptions o) -> $handle[Result[void, ImportError]]` | B | |
| `EnvBuilder` | `$cls EnvBuilder` | B | `new(EnvOptions)`, `create(dir)`, `ensure_directories(dir) -> EnvContext`, `create_configuration(ctx)`, `setup_python(ctx)`, `setup_scripts(ctx)`, `post_setup(ctx)`, `replace_variables(text, ctx)`, `install_scripts(ctx, path)`, `upgrade_dependencies(ctx)`, `create_git_ignore_file(ctx)`, `symlink_or_copy(src, dst)` |
| `EnvOptions` / ctor flags | `$struct EnvOptions` | B | `system_site_packages clear symlinks with_pip prompt upgrade_deps scm_ignore_files` |
| `EnvContext` (SimpleNamespace) | `$struct EnvContext` | B | `env_dir env_name prompt executable inc_path lib_path bin_path bin_name env_exe env_exec_cmd cfg_path` |
| `CORE_VENV_DEPS`, `main` | `CORE_ENV_DEPS`; `main` O | S | |

### 2.12 ensurepip

| Python | Vetra | St | Notes |
| :--- | :--- | :-: | :--- |
| `version()` | `bootstrap_version() -> str` | B | bundled package manager version |
| `bootstrap(root, upgrade, user, altinstall, default_pip, verbosity)` | `bootstrap(BootstrapOptions o) -> $handle[Result[void, ImportError]]` | S | installs the bundled package-manager wheel from the sealed bundle; offline only |
| `_main`, `_run_pip` | none | O | |

### 2.13 imp (removed)

`imp` was removed in Python 3.12: out of scope. Names map as: `find_module load_module reload new_module acquire_lock release_lock` to `find_spec`/`import_module`/`reload`/`module_from_spec`; `get_suffixes` to `all_suffixes`; `source_from_cache`, `cache_from_source`, `get_magic` to `util` equivalents; `PY_SOURCE PY_COMPILED C_EXTENSION PKG_DIRECTORY` constants not provided.

## 3. Core types

```vetra fragment
$struct: "EnvOptions" { bool system_site_packages; bool clear; bool symlinks; bool with_pip; Option[str] prompt; bool upgrade_deps; bool scm_ignore_files }
$struct: "BootstrapOptions" { Option[str] root; bool upgrade; bool user; bool altinstall; bool default_pip; uint8 verbosity }
$struct: "EntryPointFilter" { Option[str] name; Option[str] value; Option[str] group; Option[str] module; Option[str] attr }
$handle_type: "Module"  # opaque loaded-unit handle; attrs `name spec file path loader`
```

## 4. Error band

Band `ImportError`: numbers PENDING.

| Name | Meaning |
| :--- | :--- |
| `ERR_IMPORT_NOT_FOUND` | no spec for the name |
| `ERR_IMPORT_BAD_RELATIVE` | relative name without or beyond `package` |
| `ERR_IMPORT_LOAD_FAILED` | loader `exec_module` failed |
| `ERR_IMPORT_CIRCULAR` | circular dynamic import detected |
| `ERR_IMPORT_PACKAGE_NOT_FOUND` | metadata lookup failed |
| `ERR_IMPORT_RESOURCE_NOT_FOUND` | resource missing |
| `ERR_IMPORT_BUNDLE` | bundle importer failure |
| `ERR_IMPORT_UNSEALED` | module requires sealed-bundle verification that failed |
| `ERR_IMPORT_ENV` | virtual environment creation failure |
| `ERR_IMPORT_IO` | file access failure |
| `ERR_IMPORT_NOT_IMPLEMENTED` | stubbed item |

## 5. Decisions

| Item | Decision |
| :--- | :--- |
| Dynamic code loading | only `.vtra`/`.vbc`/sealed bundle units; sealed units verify signature before `exec_module` (`ERR_IMPORT_UNSEALED`) |
| `WindowsRegistryFinder`, `AppleFrameworkLoader` | out of scope |
| `imp`, removed `abc.Finder`, `find_loader`, `SelectableGroups` | not provided |
| `ExtensionFileLoader` | subset through `native_ffi`; requires the FFI capability |
| `run_module`/`run_path` | execute in a fresh module namespace; `alter_sys` swaps entries on `sys_runtime` under a lock |
| `ensurepip.bootstrap` | offline from bundled wheel only; no network |
| venv scripts | activation scripts for sh, fish, csh, bat, ps1 generated as text templates |

## 6. Examples

```vetra
$var: Module m <- import_module("tools.format", None).await.unwrap();
$var: str v <- version("vetra_core").unwrap();
$var: Traversable t <- files("tools").unwrap().joinpath("data.json");
```

## 7. Tests

1. `import_module` loads a package, relative name with `package` resolves, bad relative fails.
2. `find_spec` for present and absent names; `reload` re-executes; `invalidate_caches` sees a new file.
3. `cache_from_source`/`source_from_cache` round trip; `resolve_name` cases.
4. `FileFinder`/`SourceFileLoader` load from a temp dir; `BundleImporter` loads from a bundle.
5. `distribution`, `version`, `requires`, `files`, `entry_points` on a fixture dist-info.
6. `files`/`read_text`/`contents`/`is_resource`/`as_file` on a fixture package.
7. `iter_modules` and `walk_packages` list a fixture tree; `get_data` returns bytes.
8. `run_module` and `run_path` return globals; directory with entry unit runs.
9. `ModuleFinder.run_script` reports found and missing imports.
10. `create_env` makes layout with config; `EnvBuilder` hooks called in order.
11. Sealed unit with bad signature is refused.


## Python `importlib.resources`, `importlib.machinery`, `importlib.util` name checklist (add-only)

| Python name | Vetra | Decision |
| :--- | :--- | :--- |
| `resources.files`, `as_file`, `contents`, `is_resource`, `open_text`, `open_binary`, `read_text`, `read_binary`, `path`, `Package`, `Anchor`, `ResourceReader` | package resource access of the resource tables of this document (resources are named entries of the module's bundle; `as_file` extracts to a temporary path) | `files`, `read_text`, `read_binary`, `is_resource`, `contents` built; `as_file` subset; deprecated forms (`open_text`, `open_binary`, `path`) aliases; `ResourceReader` is a trait |
| `machinery.ModuleSpec` | `ModuleSpec` record | built |
| `machinery.PathFinder`, `FileFinder`, `BuiltinImporter`, `FrozenImporter`, `WindowsRegistryFinder`, `NamespaceLoader` | finder and loader kinds of the finder chain | path and file finders built; builtin and frozen map to the embedded module table; registry finder out of scope (platform entry) |
| `machinery.SourceFileLoader`, `SourcelessFileLoader`, `ExtensionFileLoader`, `AppleFrameworkLoader` | loader kinds | source loader built; sourceless maps to compiled module files; extension loader maps to the native ffi loader; Apple framework loader out of scope |
| `machinery.SOURCE_SUFFIXES`, `BYTECODE_SUFFIXES`, `DEBUG_BYTECODE_SUFFIXES`, `OPTIMIZED_BYTECODE_SUFFIXES`, `EXTENSION_SUFFIXES`, `all_suffixes()` | suffix tables (`.vtra`, compiled module suffix, native library suffix) | built as constants and `all_suffixes` |
| `util.find_spec`, `spec_from_file_location`, `spec_from_loader`, `module_from_spec`, `resolve_name`, `cache_from_source`, `source_from_cache`, `source_hash`, `decode_source`, `MAGIC_NUMBER`, `LazyLoader`, `Loader` | rows of the table above (section on `importlib.util`) | `MAGIC_NUMBER` is the compiled module magic; `LazyLoader` subset (deferred execution on first attribute access is a stub) |
