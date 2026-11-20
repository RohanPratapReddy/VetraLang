# charts: status (vars | functions | classes)

| Name (source) | Kind | Status | Note |
| :--- | :--- | :--- | :--- |
| scale (`Normalize`, `set_xlim`, `scale_*`) | function | built | linear only; log and time scales stub |
| histogram (`hist`, `histplot`, `geom_histogram`) | function | built | equal width bins, int64 |
| bar, line, scatter, heat map marks | functions | built | basic styling only |
| `boxplot violinplot pie area contour surface polar candlestick hexbin pairplot jointplot` | functions | stub | |
| `subplots`, facets, layouts, legends, ticks, colour maps, themes, annotations, fonts | functions | stub | |
| `Figure`, `Axes`, `Chart`, `Layer`, `ggplot` | classes | stub | record of layers is the intended form |
| maps and tile layers (folium, ipyleaflet, pydeck, keplergl) | functions | stub | needs the geospatial module |
| interactive zoom, hover, animation, 3D | functions | out-of-scope | browser or window toolkit |
| raster and document export | functions | stub | via the media formats module |
| web app and notebook frameworks | classes | out-of-scope | mapped to backend and devtools modules |
