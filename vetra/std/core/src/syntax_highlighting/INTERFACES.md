# Syntax highlighting module: interfaces and conventions

Facade `../syntax_highlighting.vtra`, parts in this folder. Import `$import: $sc::syntax_highlighting;` (compile with `--root sc=<vetra>/std/core/src`). Caller storage only. Input is the token stream of `lint_analysis/lexer` (trivia on for a lossless result).

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `TokenClass` | constants `HL_*` (22 classes), `HlSpan { start len class flags }` | payload enums not needed, fieldless enum possible |
| `HlColor`, `f64` luminance and ratio | packed `0xRRGGBB` in `uint64`; luminance in fixed point scale 65536; ratios in hundredths | float rung |
| `ColorDepth`, `TermCaps` | `HL_DEPTH_*`, `HlEnv` with inputs already read by the caller | environment library |
| `SemanticToken` and `$list[u32]` | `HlSemantic { line start len kind mods }`, data in `&[uint64]` | lists |

Parts: `classes` (`hl_spans`, `hl_class_name`), `theme` (`hl_theme_builtin`, `hl_srgb_linear`, `hl_luminance`, `hl_contrast_hundredths`, `hl_meets`, `hl_theme_min_contrast`), `render` (`hl_color_enabled`, `hl_detect_depth`, `hl_nearest_palette`, `hl_render_ansi`, `hl_render_html`, `hl_theme_css`), `semantic` (`hl_semantic_from_spans/encode/decode/delta/apply`). The sRGB power 2.4 is computed as the fifth root of the square, by binary search with exact 128 bit comparison, so no float and no table is needed.
