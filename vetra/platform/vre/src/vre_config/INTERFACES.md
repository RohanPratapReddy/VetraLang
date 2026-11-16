# vre_config: interfaces and conventions

Facade `../vre_config.vtra`, parts in this folder. Import `$import: $vr::vre_config;`. Level `$lang: 2;`.

## Names

`units`: `vre_size_parse` (K, M, G, T, optional B or iB), `vre_dur_parse` (ms, s, m, h, d, result in milliseconds).
`catalog`: `vre_cat_row(i)` = `key|type|default|ceiling` (76 keys of `vre.yml`, `limits.yml`, `logging.yml`, `modules.yml` plus `policy.*` and `natives.*` ceiling keys), `vre_cat_index(key)`.
`validate`: `vre_cfg_check_value(key, value)` (unknown key `VRE_E_CONFIG_UNKNOWN_KEY`, wrong type, `tc_qos` sum, ttl bounds, interval floor, clones range), `vre_cfg_check_text` (a whole flat file; unknown keys are counted, they only warn).
`layers`: `VreCfg` (eight slots, slots 1 to 6 are the layers; slot 0 is the catalog default), `VreCfgHit` (value, layer, refused), `vre_cfg_init`, `vre_cfg_get(&cfg, key, strict, &hit)`, `vre_cfg_list` (appends with `+key=value`).

## Rules

* The highest layer holding a key wins. Layer 0 is the catalog default (`hit.layer == 0` means no layer set the key).
* Ceiling keys (`ceiling` column `hi`, `lo`, `en`): layers 2 to 6 may only restrict relative to layer 1 (or the default); a refused relaxation is skipped and counted, `strict` turns it into `VRE_E_CONFIG_CEILING`; `policy.allow_override=true` in layer 1 lifts the ceiling.
* Files are used in flat `key=value` form (no YAML reader here).
