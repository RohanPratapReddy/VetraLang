# linalg_float vectors_matrices: status

| Item | Status | Notes |
| :--- | :--- | :--- |
| tiled product | done | tests gemm: hand product, a 3 by 70 times 70 by 5 product equal to the plain loop on exact integer data, status codes |
| packing into AMX panels, Strassen, sparse product | blocked | not built (the register tile of the document is the scalar accumulator) |
