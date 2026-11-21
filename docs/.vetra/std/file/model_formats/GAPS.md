# model_formats: status (vars | functions | classes)

| Name (source) | Kind | Status | Note |
| :--- | :--- | :--- | :--- |
| binary STL size rule | functions | built | |
| text STL facet count | functions | built | |
| OBJ element counts | functions | built | |
| PLY header | functions | built | |
| DXF section count | functions | built | |
| vertex and face parsing | functions and classes | stub | see the library document section 2 |
| materials, glTF, 3MF | functions and classes | stub | see the library document section 2 |
| STEP and IGES solids, meshing, boolean operations | functions and classes | stub | see the library document section 2 |
| rendering | functions and classes | stub | see the library document section 2 |
| point clouds | functions and classes | stub | see the library document section 2 |

## Value container mapping

The container is the storage value format only (`docs/conventions/unified-value-container-format.md` section 15); external formats keep their bytes and are wrapped. Part `model_formats_container`.

| Value | Container form | Status |
| :--- | :--- | :--- |
| Mesh or drawing file image (stl, obj, ply, dxf) | byte run plus content hash address | Tier one, `model_image_*` |
| Weights | record of name text and tensor pairs, scalar domain 0, shared element type per call | Tier two, `model_weights_*`; a true map struct (sorted keys) and mixed element types per call remain; safetensors or gguf parsing is outside the module |
