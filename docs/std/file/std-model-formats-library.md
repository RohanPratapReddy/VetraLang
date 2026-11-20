# MODEL FORMATS LIBRARY ($std::file::model_formats)

- **NOTE**: One function module for three dimensional model and CAD file headers. Source libraries merged: trimesh, pyvista, open3d (mesh loaders), ezdxf (drawing exchange files), cadquery (STEP/STL export), numpy-stl, Go and Rust mesh crates. Geometry kernels, meshing and rendering are out of scope. Snake_case, no brand names in identifiers. Pure `COMPUTE` over a byte buffer.

## 1. Purpose and internals
Loaders identify a format by cheap header checks before parsing. Binary STL has an 80 byte header, a little endian uint32 triangle count and 50 bytes per triangle (normal, three vertices, 2 byte attribute): the file size must equal `84 + 50 n` (a file starting with `solid` that satisfies the size rule is still binary). Text STL: `solid` then `facet normal` blocks. Wavefront OBJ lines: `v`, `vt`, `vn`, `f`. PLY: `ply`, `format ascii|binary_little_endian|binary_big_endian 1.0`, `element vertex N`, `element face M`, `end_header`. ASCII DXF is pairs of lines (group code, value); a `0` group with value `SECTION` opens each section.

## 2. Mapping
| Source | Vetra |
| :--- | :--- |
| `trimesh.load` STL binary detection, `numpy-stl` `mesh.Mesh.from_file`, `open3d.io.read_triangle_mesh` | `model_stl_binary_info(bytes, &triangles)` |
| text STL `facet normal` count, `pyvista.read` | `model_stl_text_count(text, &facets)` |
| OBJ element counts (`trimesh` OBJ loader, `tinyobjloader`) | `model_obj_counts(text, &v, &vt, &vn, &f)` |
| PLY header (`plyfile`, `open3d`, `trimesh`) | `model_ply_header(text, &format, &vertices, &faces)` |
| `ezdxf.readfile` section scan | `model_dxf_sections(text, &sections)` |
| vertex and face parsing (floating point), normals, materials (MTL), glTF, 3MF, STEP and IGES B-rep (cadquery, OpenCascade), meshing, boolean operations, rendering (pyvista), point clouds (open3d), DXF entities and layers | stubs (GAPS.md): float rung and a geometry kernel |
## 3. Error band
`ERR_MODEL_FORMAT` 1, `ERR_MODEL_SIZE` 2, `ERR_MODEL_SYNTAX` 3.
## 4. Design in Vetra code format
```vetra
$fn:"model_stl_binary_info"(&[uint8] b, &uint64 triangles) -> int64;
$struct:"Mesh" { $list[Vec3] vertices; $list[[uint32; 3]] faces; }   # float rung
```
## 5. Edge cases and notes
A size mismatch is reported as `ERR_MODEL_SIZE`, not as text: callers then try the text check. Counts are read, not trusted for allocation (a declared 4 billion triangles in a short file fails the size rule first). Line counting treats LF only (CRLF files still count because the word follows the line start).
## 6. Test plan
`tests/stdlib/misc_modules/model_formats_basic`: binary size rule, text counts, OBJ counts, PLY header with errors, DXF sections. Later: truncated and oversized inputs, real file samples.

## Value container mapping

The container is the storage value format only (`docs/conventions/unified-value-container-format.md` section 15); external formats keep their bytes and are wrapped. Part `model_formats_container`.

| Value | Container form | Status |
| :--- | :--- | :--- |
| Mesh or drawing file image (stl, obj, ply, dxf) | byte run plus content hash address | Tier one, `model_image_*` |
| Weights | record of name text and tensor pairs, scalar domain 0, shared element type per call | Tier two, `model_weights_*`; a true map struct (sorted keys) and mixed element types per call remain; safetensors or gguf parsing is outside the module |
