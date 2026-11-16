# ml_unsupervised_manifold: status of the document

Rigorous tests still to write: known answer tables against the reference libraries (the smoke cases check an independent host oracle of the same algorithm), edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 k-means, other clustering, GMM | subset | integer one dimensional and float k-means, DBSCAN, diagonal covariance GMM; hierarchical, spectral, biclustering, full covariance GMM blocked |
| 2 covariance, decomposition, manifold, random projection | subset | PCA (covariance and Jacobi eigen), transform; SVD forms, ICA, NMF, t-SNE, manifold blocked; `mlu_pca_fit` no argument stub kept |
| 3 state machine, export | blocked | directives |
