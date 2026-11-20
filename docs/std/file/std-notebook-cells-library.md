# NOTEBOOK CELLS LIBRARY ($std::file::notebook_cells)

- **NOTE**: One function module for notebooks as ordered cells. Source libraries merged: jupytext and the percent format (`# %%`) used by Spyder, VS Code and marimo exports, nbformat, nbconvert (`--execute`), papermill (parameterized execution), jupyterlab and ipykernel (kernels). The kernel protocol and rich outputs are stubs; JSON notebook files use `std-file-json-jsonl-library.md`. Snake_case, no brand names in identifiers.

## 1. Purpose and internals
A notebook is a list of cells (code, markdown, raw). The percent format stores it as a script: `# %%` starts a cell, `# %% [markdown]` or `[md]` a markdown cell, `# %% [raw]` a raw cell; text before the first marker is a code cell. Execution (papermill, nbconvert, jupyter-execute): cells run in order in one kernel; markdown and raw cells are skipped; the first failing cell stops the run (unless `allow_errors`).

## 2. Mapping
| Source | Vetra |
| :--- | :--- |
| `jupytext.reads(text, 'py:percent')`, `nbformat.v4.new_notebook` cells, marimo/VS Code cell markers | `nb_split(text, kinds, offs, lens, &count)` (kinds `NB_CODE`, `NB_MARKDOWN`, `NB_RAW`) |
| `nbconvert.preprocessors.ExecutePreprocessor.preprocess`, `papermill.execute_notebook` control flow, `nbclient.NotebookClient.execute` | `nb_run(kinds, count, runner, &failed, &status)` with a runner function per cell (`NB_ERR_FAILED`) |
| kernel start, message protocol (`ipykernel`, `jupyter_client`), outputs (stream, display_data, execute_result, error), execution counts, parameter injection (`papermill` parameters cell), `.ipynb` JSON read and write, HTML/PDF export (`nbconvert`), interactive widgets, `jupyterlab` server and extensions | stubs (GAPS.md) |
## 3. Error band
`ERR_NB_FULL` 1, `ERR_NB_FAILED` 2.
## 4. Design in Vetra code format
```vetra
$fn:"nb_run"(&[uint64] kinds, uint64 count, $fn(uint64) -> int64 runner, &uint64 failed, &int64 cell_status) -> int64;
$class: "Kernel" { $method: "execute"(str code) -> Result[Outputs, KernelError]; }   # later, over the process library
```
## 5. Edge cases and notes
Marker lines are exact prefixes (`# %%`); a marker inside a string is still a marker, as in the reference tools. Cell bodies keep their trailing newline. Executing untrusted notebooks runs arbitrary code: use the sandboxing modules of the systems library.
## 6. Test plan
`tests/stdlib/misc_modules/notebook_cells_basic`: kinds, bodies, preamble cell, stop at first failure, no markers, empty, full. Later: round trip with the JSON form.

## Value container mapping

The container is the storage value format only (`docs/conventions/unified-value-container-format.md` section 15); external formats keep their bytes and are wrapped. Part `notebook_cells_container`.

| Value | Container form | Status |
| :--- | :--- | :--- |
| Percent script text | byte run plus content hash address | Tier one, `nb_image_*` |
| Cells (kind, text) | struct of text children | Remaining |
