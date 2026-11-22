# linalg_float matrix_tensor: status

| Item | Status | Notes |
| :--- | :--- | :--- |
| mixed precision product | done | tests dispatch: a cancellation (1e16, 1, -1e16) that the plain accumulation loses, checks |
| float16 or float32 tensor core accumulation, backend probing | blocked | no float16 or float32 arithmetic in the std profile |
