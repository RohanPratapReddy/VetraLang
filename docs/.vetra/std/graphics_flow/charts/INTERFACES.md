# charts: interfaces

Facade `vpi.vtra`; import `$import: $gf::charts;` (compile with `--root gf=<vetra>/std/graphics_flow`). Level 1, no allocation. Integer geometry; output is SVG text in a caller buffer.

* Statuses: 0 ok, 1 `ERR_CHART_FULL`, 2 `_EMPTY`, 3 `_RANGE`, 4 `_LENGTH`.
* `svg`: `chart_scale`, `chart_histogram`, `chart_bar_svg`, `chart_line_svg`, `chart_scatter_svg`, `chart_heatmap_svg`.
