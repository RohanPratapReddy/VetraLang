# vre_install: interfaces and conventions

Facade `../vre_install.vtra`, parts in this folder. Import `$import: $vr::vre_install;`. Level `$lang: 2;`.

## Names

`steps`: `VreSteps` (count, step ids, default_after, previous), `VRE_STEP_*`, `vre_step_name`, `vre_upgrade_steps(installed, current, new, &steps)`, `vre_set_default`, `vre_rollback(installed, previous, resumed_from_new_checkpoint)`, `vre_remove_home(installed, current, version, out)`, `vre_conf_action(is_policy, digest_now, digest_prev)`, `vre_state_action(kind)`, `vre_resume_allowed(ckpt_build, running_build)`, `vre_uninstall_extras`.

## Rules

* Installed homes are a comma separated version list; the default is one version. Upgrade is side by side only; an existing version is a conflict; the default is moved by the last step; rollback moves it back and never needs the network.
* Highest version of the same major is chosen by `vre_select_runtime` (module `vre_modules`); a new major is never selected automatically.
* Configuration on upgrade: unmodified files replaced, modified files kept with a `.new` copy, policy files never touched. A checkpoint under a different build id is refused (integrity class).
