# Standard library merge map: domain libraries

Old name to new name for the libraries merged in the domain pass (machine and deep learning, physical sciences, cryptography, loom reference tables, web platform). The mechanics are those of [`merge-map.md`](merge-map.md): a merged library is one module folder whose parts are separate files, one `vpi.vtra` facade with one `$export` surface (`$all` when any merged facade exported `$all`, otherwise the union of the lists), one `INTERFACES.md` and one `GAPS.md` (each old file is kept as a section named after its former module), and one document. In a merged document the first document keeps its section numbers; each added document becomes a new top level section (its title) followed by its former sections renumbered by a fixed offset (given per row). Part files are named `<area>_<former part>` and keep the language pragma they had. Imports between former modules became relative part imports inside the new package; a facade import of a former module became one import per part of that module, so the visible names of every unit are the same as before.

Language levels are kept apart as for `advanced_math_float`: a level six or level eight part is never put into a level one module. Names are function based, without acronyms or brand names (module and part names only; identifier prefixes such as `dlc_`, `mlc_`, `tdl_` are unchanged).

## Batch 9: machine learning and deep learning (`std/ml_dl`, root `$sm`)

| Old | New |
| :--- | :--- |
| `dl_core/{core,floatops,autograd}`, `dl_layers_functional/core`, `dl_optimizers_schedules/core` | `deep_learning/{tensors_core,tensors_float_ops,tensors_autograd}`, `layers`, `optimizers` |
| `dl_data_amp_distributions/{core,dist}`, `dl_distributed_compiler_deploy/{core,coll}`, `dl_domains_vision_text_audio/{core,floats}` | `deep_learning/{precision_core,precision_distributions}`, `{distributed_core,distributed_collectives}`, `{domains_core,domains_floats}` |
| `airllm/core`, `vllm/{core,floats}` | `deep_learning/layered_inference`, `{paged_serving_core,paged_serving_floats}` (brand names removed from module and part names) |
| `training/{core,floats}`, `quantization_compression/{core,floats}`, `model_format/{core,tensor}`, `pipeline_utils/core` | `deep_learning/{training_core,training_floats}`, `{quantization_core,quantization_floats}`, `{model_format_core,model_format_tensor}`, `pipeline_utilities` |
| `ml_preprocessing_features`, `ml_linear_svm_neighbors`, `ml_trees_ensembles`, `ml_unsupervised_manifold`, `ml_eval_pipelines_datasets` (part `core` each) | `machine_learning/{preprocessing_features,linear_support_vector_neighbors,trees_ensembles,unsupervised_manifold,evaluation_pipelines_datasets}` |
| `dataloader_tensordata/{core,generic}` (level eight) | `deep_learning_data_loading/{data_loading_core,data_loading_generic}` (separate module: level eight) |
| `ml_core/core` (level eight) | `machine_learning_estimator/estimator` (separate module: level eight) |
| `$sm::<old module>` | `$sm::deep_learning::base`, `$sm::machine_learning::base`, `$sm::deep_learning::data_loading`, `$sm::machine_learning::estimator` |
| `std-dl-library.md` (first, offset 0) | `std-deep-learning-library.md` |
| `std-dl-layers-functional` 8, `std-dl-optimizers-schedules` 14, `std-dl-data-amp-distributions` 18, `std-dl-distributed-compiler-deploy` 24, `std-dl-domains-vision-text-audio` 29, `std-dataloader-and-tensordata` 34, `std-model-format-and-serialization` 45, `std-quantization-compression` 51, `std-dl-training` 63, `std-dl-airllm` 78, `std-dl-vllm` 91, `std-dl-pipeline-utils` 104 (each `-library.md`) | sections of `docs/std/ml-dl/std-deep-learning-library.md` (offset in the row) |
| `std-ml-library.md` (first, offset 0) | `std-machine-learning-library.md` |
| `std-ml-preprocessing-features` 6, `std-ml-linear-svm-neighbors` 13, `std-ml-trees-ensembles` 19, `std-ml-unsupervised-manifold` 27, `std-ml-eval-pipelines-datasets` 32 | sections of `std-machine-learning-library.md` |
| tests (suite `tests/stdlib/ml_dl`) | unchanged names; only the imports changed (`$sm::deep_learning::base`, ...) |

## Batch 10: physical sciences (`std/science`, root `$sm`)

| Old | New |
| :--- | :--- |
| `science/core` (dimensions, constants, uncertainty), `mechanics/core`, `optics/core`, `thermodynamics/core`, `electrodynamics/core`, `electrical_powersystems/core`, `quantum/core` (level one) | `physics/{foundations,mechanics,optics,thermodynamics,electrodynamics,electrical_power_systems,quantum}` |
| `science_float/physics` (level six) | `physics_float/physics` (stays a separate module: level six) |
| `$sm::science`, `$sm::mechanics`, ..., `$sm::science_float` | `$sm::physics::base`, `$sm::physics::float` |
| `std-science-library.md` (first) | `std-physics-library.md` |
| `std-science-mechanics-kinematics` 8, `std-science-optics` 19, `std-science-thermodynamics` 28, `std-science-electrodynamics` 39, `std-science-electrical-powersystems` 46, `std-science-quantum` 61 | sections of `std-physics-library.md` |
| tests (suite `tests/stdlib/science`) | unchanged names |

## Batch 11: cryptography (`std/crypto`, root `$cr`)

| Old | New |
| :--- | :--- |
| `hash_kdf/<part>` | `primitives/hash_<part>` (`alg`, `argon_kdf`, `blake2`, `errors`, `hmac`, `kdf`, `keccak`, `otp`, `scrypt`, `sha1`, `sha_ext`) |
| `math_rng/<part>` | `primitives/number_<part>` (`bignum`, `chacha_rng`, `errors`, `field`) |
| `symmetric/<part>` | `primitives/cipher_<part>` (`aes`, `aes_aead`, `aes_modes`, `chacha`, `chacha_aead`, `poly_mac`) |
| `dh_ecc/<part>` | `primitives/curve_<part>` (`edwards`, `montgomery`) |
| `ssl_tls/<part>`, `x509_pki/<part>` | `secure_transport/transport_<part>`, `certificate_<part>` (`x509_pki/certificate` became `certificate_validation`) |
| `pq_protocols/<part>`, `zk_mpc_fhe/<part>` | `advanced_schemes/post_quantum_<part>`, `proof_computation_<part>` |
| `core` | unchanged (the foundation every other crypto module imports) |
| `$cr::hash_kdf`, `$cr::math_rng`, `$cr::symmetric`, `$cr::dh_ecc`, `$cr::<old>::<part>` | `$cr::primitives`, `$cr::primitives::<new part>` |
| `$cr::ssl_tls`, `$cr::x509_pki` | `$cr::secure_transport` |
| `$cr::pq_protocols`, `$cr::zk_mpc_fhe` | `$cr::advanced_schemes` |
| `std-crypto-hash-kdf-library.md` (first), `-math-rng` 7, `-symmetric` 17, `-dh-ecc` 33 | `std-crypto-primitives-library.md` |
| `std-ssl-tls-library.md` (first), `std-crypto-x509-pki-library` 9 | `std-crypto-secure-transport-library.md` |
| `std-crypto-pq-protocols-library.md` (first), `std-crypto-zk-mpc-fhe-library` 24 | `std-crypto-advanced-schemes-library.md` |
| tests | the suites `hash_kdf`, `math_rng`, `symmetric`, `dh_ecc`, `x509_pki`, `crypto_ext` keep their folders and cases (their generators, contract tables and mutation tables are per module); their `run.sh` calls the contract check with the merged module and document, `mutation.table` paths use the new part names, `doc_census.counts` hold the census of the merged document |

## Batch 12: loom reference tables and web platform

| Old | New |
| :--- | :--- |
| `std/loom/export/{names,text}`, `ownership/{matrix,text}`, `migration/table` (level nine) | `std/loom/reference_tables/{export_names,export_text,ownership_matrix,ownership_text,migration}`; `std/loom/vpi.vtra` lists `reference_tables` instead of the three modules |
| `std-loom-export-library.md` (first), `std-loom-ownership-library` 15, `std-loom-migration-library` 31 | `std-loom-reference-tables-library.md` |
| `std/net/abort_signals/signals`, `event_streams/sse`, `browser_storage/storage` | `std/net/web_platform/{abort_signals,event_streams,browser_storage}` |
| local status numbers `ERR_SSE_*` 1, 2 and `ERR_WSTORE_*` 1 .. 3 | 4, 5 and 6 .. 8 (one registry namespace: `ERR_ABORT_*` keep 1 .. 3); the tests compare by name |
| `std-abort-signals-library.md` (first), `std-event-streams-library` 7, `std-browser-storage-library` 14 | `docs/std/net/std-web-platform-library.md` (these documents number their sections at second level; the added titles became second level sections) |
| tests | the cases stay in `tests/stdlib/loom` and `tests/stdlib/misc_modules`; imports changed |

## Not merged, with the reason

- Loom: `architecture`, `channels`, `consensus`, `execution`, `identity`, `memory`, `messaging`, `networking`, `pipelines`, `storage` (level one) and `build_deploy`, `compilers`, `observability` (level nine) are generated one to one from the parts of the loom specification and each has its own archetype modules, finite state tables and error rows; their jobs differ (for example channels are in process concurrency primitives, messaging holds external gateways). `blueprints` (worked applications) and `testing` (oracles) are tables but have different jobs from the reference tables. `sysdgn` stays inside loom as asked.
- Net singles `message_queue` (broker free queue), `remote_shell` (target parsing and command quoting), `directory_services` (distinguished names): each has its own job; the nearest existing part, `net/net` `automation_ssh` (SSH algorithm negotiation for network devices), is another job and `net/net` is level nine while these are level one.
- File singles `geospatial_formats`, `lakehouse_tables`, `model_formats`, `notebook_cells`, `object_store`: each is a different format family; the neighbours `parquet_arrow` and `external_store_formats` are level nine and encode or screen files, while `lakehouse_tables` keeps a snapshot log and `object_store` plans keys and uploads.
- Db singles `time_series` (buckets, resampling) and `vector_index` (nearest neighbour search): not the same job as `nosql` documents and key value stores or as each other.
- Systems single `container_images`: no module with the same job.
