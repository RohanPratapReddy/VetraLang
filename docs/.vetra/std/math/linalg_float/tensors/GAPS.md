# linalg_float tensors: status

| Item | Status | Notes |
| :--- | :--- | :--- |
| einsum | done | tests einsum: products, transposes, sums, diagonal and trace, dot, outer, three operands, batches, broadcasting, hostile expressions |
| ellipsis, contraction path planning, tensor decompositions | blocked | not built; the planning stage of the document pipeline is the single nested loop over all labels |
