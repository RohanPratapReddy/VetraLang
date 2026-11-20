# GEOSPATIAL FORMATS LIBRARY ($std::file::geospatial_formats)

- **NOTE**: One function module for geospatial data primitives and file formats. Source libraries merged: geopandas, shapely (WKT), pyproj, rasterio, fiona, pyogrio, laspy, gpxpy, geopy (Python); geohash libraries; Go `geo` packages; Rust `geo`, `geohash`, `shapefile` crates; Java GeoTools; GDAL/OGR format drivers. Coordinate transformations (pyproj, PROJ) and geometry algorithms (shapely, GEOS) need floating point and are stubs. Snake_case, no brand names in identifiers. Coordinates are int64 micro degrees.

## 1. Purpose and internals
Geohash interleaves longitude and latitude bisection bits (longitude first), five bits per base 32 character (alphabet `0123456789bcdefghjkmnpqrstuvwxyz`); a prefix names a containing cell. The integer implementation bisects on values scaled by 2^20, so it is exact for 12 characters. Text geometry (WKT) `POINT (x y)` is read to micro degrees. The TIFF family header (byte order mark `II` or `MM`, magic 42 classic or 43 big, offset of the first image directory) is the entry of GeoTIFF and cloud optimized GeoTIFF; the shapefile main header holds file code 9994 (big endian), length in words, version 1000 and the shape type (little endian).

## 2. Mapping
| Source | Vetra |
| :--- | :--- |
| `geohash.encode`, `geohash2`, Go `geohash.Encode`, Rust `geohash::encode` | `geo_geohash_encode(lat, lon, precision, out)` |
| `geohash.decode_exactly`, `bounds`, `decode_bbox` | `geo_geohash_decode(hash, &lat_lo, &lat_hi, &lon_lo, &lon_hi)` |
| `shapely.wkt.loads('POINT (x y)')`, `geopandas.GeoSeries.from_wkt`, OGR `CreateGeometryFromWkt` (points) | `geo_wkt_point(text, &x, &y)` |
| `box(minx, miny, maxx, maxy).contains`, `GeoDataFrame.cx`, `total_bounds` tests | `geo_bbox_contains(min_x, min_y, max_x, max_y, x, y)` |
| `rasterio.open` driver probe (GTiff, COG), `tifffile.TiffFile`, GDAL `GTiff` identify | `geo_tiff_header(bytes, &little, &big, &first_ifd)` |
| `fiona.open`, `pyogrio.read_dataframe`, `geopandas.read_file` (ESRI Shapefile identify) | `geo_shp_header(bytes, &file_bytes, &shape_type)` |
| other WKT types (LINESTRING, POLYGON, MULTI*), WKB, GeoJSON, GeoPackage, KML, GPX (`gpxpy`), LAS and LAZ (`laspy`), NetCDF georeferencing, tile schemes, GeoParquet | stubs (GAPS.md): geometry trees need generics and the json, xml and sqlite modules |
| coordinate reference systems and transformations (`pyproj.Transformer`, `CRS`), distances (`geopy.distance`, haversine, geodesic), buffers, unions, intersections, spatial indexes (R-tree), reprojection and resampling (`rasterio.warp`), `xarray` labelled grids | stubs: float rung, `std-advanced-math-library.md` |
## 3. Error band
`ERR_GEO_FULL` 1, `ERR_GEO_RANGE` 2, `ERR_GEO_SYNTAX` 3, `ERR_GEO_FORMAT` 4.
## 4. Design in Vetra code format
```vetra
$fn:"geo_geohash_encode"(int64 lat, int64 lon, uint64 precision, &[uint8] out) -> int64;
$enum: "Geometry" { Point(Coord), Line($list[Coord]), Polygon($list[$list[Coord]]), Multi($list[Geometry]) }   # later, generics rung
```
## 5. Edge cases and notes
Longitude 180 and latitude 90 map into the last cell (the interval test is `>=`). Micro degrees give about 0.1 m resolution; a geohash of 12 characters is finer, so decoding bounds are rounded outward. WKT numbers keep at most six fraction digits (extra digits are dropped, not rounded). Header checks read only the first bytes and do not validate the rest.
## 6. Test plan
`tests/stdlib/misc_modules/geospatial_formats_basic`: geohash against an independent floating point bisection (`u4pruydq`, `6gkzwgjz`, poles, corners), decode bounds, WKT forms and errors, TIFF both orders and the big variant, shapefile header. Later: 10000 random coordinates round trip, nested prefix property.

## Value container mapping

The container is the storage value format only (`docs/conventions/unified-value-container-format.md` section 15); external formats keep their bytes and are wrapped. Part `geospatial_formats_container`.

| Value | Container form | Status |
| :--- | :--- | :--- |
| Raster or vector file image (tiff, shapefile, text geometry) | byte run plus content hash address | Tier one, `geo_image_*` |
| Points, boxes, raster bands | struct and tensor | Remaining |
