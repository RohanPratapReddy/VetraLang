# vbf_gradient_rules: status against docs/platform/vbf/29 section 7

| Item | Status |
| :--- | :--- |
| rows | 177: arith 13, elem 31, special 35, complex 25, integer 13, control 2, convert 6, vector 20, transform 25, loop 7 |
| engine side | the engine (autograd, GST) does not read the table yet; the table is the data it will read |
| derivative rows with numeric rule | `fdigamma`, `fairy_ai`, `fairy_bi`, `fzeta`, and the order or shape arguments of `fbessel_j`, `fbessel_y`, `fhurwitz`, `fpolylog`, `fgammainc`, `fgammaincc`, `fbetainc` |
| transform and loop rows | descriptive text in `d0` to `d2` (the operations they name, such as `idft` or `correlate`, are engine level patterns, not VBF operations); validation skips them |
| second derivatives | not tabulated: the engine differentiates the first derivative templates |
