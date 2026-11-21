# Execution engine (policy model and stubs)

`src/execution.vtra` plus parts in `src/execution/`: ExecEngineError band, the four execution models with MISE voting and the SIME divergence rule, tier design points and the page_migrate price, traffic controller policy (watermarks, clones, checkpoint floor, fallback ladder) and stubs for everything that needs the host. Tier names and the engine control registry come from `engine_controls` (import root `ec`). Interfaces: `src/execution/INTERFACES.md`. Smoke tests: `sh tests/platform/vvm/executor/run.sh`.
