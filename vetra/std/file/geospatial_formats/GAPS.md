# geospatial_formats: status (vars | functions | classes)

| Name (source) | Kind | Status | Note |
| :--- | :--- | :--- | :--- |
| geohash encode and decode | functions | built | |
| text point reader | functions | built | |
| bounding box test | functions | built | |
| TIFF family header | functions | built | |
| shapefile header | functions | built | |
| other geometry types, WKB, GeoJSON, GeoPackage, KML, GPX, LAS | functions and classes | stub | see the library document section 2 |
| coordinate reference systems and transformations | functions and classes | stub | see the library document section 2 |
| distances, buffers, unions, spatial indexes | functions and classes | stub | see the library document section 2 |
| raster reprojection and resampling | functions and classes | stub | see the library document section 2 |
| labelled grids | functions and classes | stub | see the library document section 2 |

## Value container mapping

The container is the storage value format only (`docs/conventions/unified-value-container-format.md` section 15); external formats keep their bytes and are wrapped. Part `geospatial_formats_container`.

| Value | Container form | Status |
| :--- | :--- | :--- |
| Raster or vector file image (tiff, shapefile, text geometry) | byte run plus content hash address | Tier one, `geo_image_*` |
| Points, boxes, raster bands | struct and tensor | Remaining |
