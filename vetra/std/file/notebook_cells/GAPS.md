# notebook_cells: status (vars | functions | classes)

| Name (source) | Kind | Status | Note |
| :--- | :--- | :--- | :--- |
| percent format cell splitting | functions | built | |
| sequential execution with stop on failure | functions | built | |
| kernel protocol and outputs | functions and classes | stub | see the library document section 2 |
| JSON notebook files | functions and classes | stub | see the library document section 2 |
| parameter injection | functions and classes | stub | see the library document section 2 |
| export and widgets | functions and classes | stub | see the library document section 2 |

## Value container mapping

The container is the storage value format only (`docs/conventions/unified-value-container-format.md` section 15); external formats keep their bytes and are wrapped. Part `notebook_cells_container`.

| Value | Container form | Status |
| :--- | :--- | :--- |
| Percent script text | byte run plus content hash address | Tier one, `nb_image_*` |
| Cells (kind, text) | struct of text children | Remaining |
