# dsa_algorithms interfaces
Generic algorithms take slices and a closure `fn(T, T) -> bool less`; scratch slices are caller supplied. Absent results are the slice length. Graph functions take a dense n * n int64 matrix (DG_INF = no edge). Statuses: dsa error codes.
