# CHARTS LIBRARY ($std::graphics_flow::charts)

- **NOTE**: One function module for statistical and scientific charts as vector markup. Source libraries merged here: matplotlib (pyplot), seaborn, plotly, altair, bokeh, holoviews, hvplot, plotnine, missingno, folium, ipyleaflet, pydeck, keplergl (Python); the chart parts of Dear ImGui plots, Qt Charts, Java `javax.swing` chart toolkits, and the JavaScript charting libraries named in the PDF. Interactive web dashboards and notebooks (streamlit, gradio, dash, panel, shiny, marimo, chainlit, mesop, jupyterlab, nbconvert, papermill) are application frameworks, mapped in section 2.5 to the backend and devtools modules, not charts.
- **NOTE**: Snake_case, no brand names in identifiers. Pure `COMPUTE`, bounded output buffer, integer geometry (fractions are scaled by the caller until floats are common on the target).

## 1. Purpose and internals
A chart is a data to scale to marks pipeline. The reference model (grammar of graphics as in altair, plotnine, seaborn objects): a scale maps a data domain onto a pixel range linearly; marks (rectangles, polylines, circles) are placed with scaled coordinates; axes are lines at the margins; statistics (histogram binning, KDE, box statistics) precede marks. matplotlib computes the same with transforms (data, axes, figure, display coordinates); plotly and bokeh serialise the same specification as JSON for a browser renderer. This module implements the scale, the equal width histogram rule (last bin closed on the right, as numpy and matplotlib do), and four mark layouts written as SVG text.

## 2. Mapping
### 2.1 Scales and statistics
| Source | Vetra |
| :--- | :--- |
| matplotlib `ax.set_xlim`, `Normalize`, `scale_linear`, altair `scale`, plotnine `scale_x_continuous` | `chart_scale(v, dmin, dmax, pmin, pmax)` |
| `numpy.histogram`, `plt.hist`, `sns.histplot`, `px.histogram`, altair `bin`, plotnine `geom_histogram` | `chart_histogram(values, nbins, counts, &lo, &hi)` |
### 2.2 Marks
| Source | Vetra |
| :--- | :--- |
| `plt.bar`, `sns.barplot`, `px.bar`, altair `mark_bar`, plotnine `geom_bar`, bokeh `vbar` | `chart_bar_svg(values, width, height, out, &len)` (non negative values) |
| `plt.plot`, `sns.lineplot`, `px.line`, altair `mark_line`, `geom_line`, bokeh `line` | `chart_line_svg(xs, ys, width, height, out, &len)` |
| `plt.scatter`, `sns.scatterplot`, `px.scatter`, altair `mark_circle`, `geom_point`, bokeh `scatter` | `chart_scatter_svg(xs, ys, width, height, radius, out, &len)` |
| `plt.imshow`, `sns.heatmap`, `px.imshow`, altair `mark_rect`, `geom_tile`, missingno `matrix` | `chart_heatmap_svg(cells, rows, cols, cell, out, &len)` (gray scale) |
### 2.3 Everything else (stubs, in GAPS.md)
`boxplot`, `violinplot`, `pie`, `area`, `contour`, `surface`, `polar`, `candlestick`, `hexbin`, `pairplot`, `jointplot`, `facet grids`, `subplots` and layout managers, colour maps and palettes, legends, tick locators and formatters, annotations, text and fonts, themes and styles, interactive zoom and hover, animation, 3D, maps and tile layers (folium, ipyleaflet, pydeck, keplergl), raster export (PNG, PDF) and the JSON specification forms of plotly, altair (Vega-Lite) and bokeh.
### 2.4 Output formats
The result is SVG text (`image/svg+xml`); raster conversion belongs to the media formats module (`std-file-media-formats-library.md`), display to `std-disp-library.md`.
### 2.5 Application frameworks that host charts
streamlit, gradio, dash, panel, shiny, marimo, chainlit, mesop: `std-backend-fullstack-library.md` (pages and callbacks); jupyterlab, ipykernel, nbconvert, papermill: notebook execution, not built (devtools); Dear ImGui plotting: the `graphics` module immediate mode surface.
## 3. Error band
`ERR_CHART_FULL` 1, `_EMPTY` 2, `_RANGE` 3, `_LENGTH` 4.
## 4. Design in Vetra code format
```vetra
$fn:"chart_histogram"(&[int64] values, uint64 nbins, &[uint64] counts, &int64 lo, &int64 hi) -> int64;
$fn:"chart_line_svg"(&[int64] xs, &[int64] ys, int64 width, int64 height, &[uint8] out, &uint64 len) -> int64;
```
Later forms: `Chart` record with layers of marks and one scale per channel (the grammar of graphics), rendering to SVG, raster and the JSON specification.
## 5. Edge cases and notes
A degenerate domain maps to the range start. A histogram of constant data puts every value in bin zero. Equal x values draw a vertical line, not a division error. Output is plain markup with integer attributes only: no user text is inserted, so there is no markup injection; text labels, when added, must be escaped by the html module. Bar charts reject negative values instead of drawing a baseline.
## 6. Test plan
`tests/stdlib/misc_modules/charts_basic`: histogram counts against the equal width rule, exact markup of the four charts for small data, all error statuses. Later: rendering of the SVG by an external viewer, 10000 point charts, tick generation against matplotlib `MaxNLocator`.
