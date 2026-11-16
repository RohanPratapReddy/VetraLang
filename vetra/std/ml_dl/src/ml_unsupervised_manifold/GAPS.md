# ml_unsupervised_manifold: status of the document

Rigorous tests still to write: known answer tables against the reference libraries, edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 k-means, other clustering, biclustering, GMM | subset | one dimensional integer k-means with deterministic init; DBSCAN, hierarchical, spectral, GMM blocked (floats, graphs) |
| 2 covariance, decomposition, manifold, random projection | blocked | eigen and SVD need floats, `mlu_pca_fit` stub |
| 3 state machine, export | blocked | directives |
