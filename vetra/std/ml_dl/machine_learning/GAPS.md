# machine_learning: gaps

## preprocessing and features (parts `preprocessing_features`)

Rigorous tests still to write: known answer tables against the reference libraries (the smoke cases check an independent host oracle of the same algorithm), edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 scalers | subset | min max (Q16 and float64), standard, robust, Yeo-Johnson power transform with maximum likelihood lambda; quantile, spline, Box-Cox blocked; `mlp_power_transform` no argument stub kept |
| 1 encoders, discretizers | subset | label encoding, one hot index, uniform bins; target encoders blocked |
| 2 imputation | subset | integer mean; float mean, median, most frequent; KNN and iterative imputers blocked |
| 3 feature extraction, selection | subset | hashing trick bucket; TF-IDF on a count matrix; tokenising vectorizers, patches, selectors blocked (strings) |
| 4 errors, parameter reference | subset | band constants |

## linear models, support vector machines, neighbors (parts `linear_support_vector_neighbors`)

Rigorous tests still to write: known answer tables against the reference libraries (the smoke cases check an independent host oracle of the same algorithm), edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 OLS, Ridge, Lasso, ElasticNet | subset | multi feature OLS and Ridge (Gauss-Jordan), Lasso and ElasticNet by coordinate descent, one feature integer OLS kept; LARS, OMP blocked |
| 2 logistic, SGD, GLM, isotonic | subset | binary L2 logistic by Newton, perceptron step; multinomial, SGD, GLM, isotonic blocked |
| 2 SVM, kernel ridge, kernel approximation | subset | binary SVM by simple SMO (linear and RBF); other kernels, multiclass, kernel ridge blocked |
| 3 neighbors | subset | brute force KNN classify and regress, one dimensional integer lookup; KD and ball trees blocked |
| 3 naive Bayes, LDA, GP, cross decomposition | subset | Gaussian naive Bayes, LDA (shared covariance); GP, QDA, cross decomposition blocked; `mll_fit_float` no argument stub kept |

## trees and ensembles (parts `trees_ensembles`)

Rigorous tests still to write: known answer tables against the reference libraries (the smoke cases check an independent host oracle of the same algorithm), edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 decision trees, export | subset | Gini, entropy and squared error trees on many features (best split, midpoint thresholds, depth and leaf size limits), float table prediction, integer one feature split kept; cost complexity pruning, tree text export blocked |
| 2 forests, boosting, HistGBDT, voting, stacking, isolation | subset | bootstrap forests (all features per split, LCG), squared error gradient boosting; boosting classifiers, histogram boosting, voting, stacking, isolation blocked; `mlt_fit_forest` no argument stub kept |
| 3 meta estimators, MLP, RBM | blocked | needs the other modules as generic estimators |
| 4 importances, TreeSHAP | blocked | not built |
| 5 state machine, ML to DL bridge | blocked | directives |

## unsupervised and manifold (parts `unsupervised_manifold`)

Rigorous tests still to write: known answer tables against the reference libraries (the smoke cases check an independent host oracle of the same algorithm), edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 k-means, other clustering, GMM | subset | integer one dimensional and float k-means, DBSCAN, diagonal covariance GMM; hierarchical, spectral, biclustering, full covariance GMM blocked |
| 2 covariance, decomposition, manifold, random projection | subset | PCA (covariance and Jacobi eigen), transform; SVD forms, ICA, NMF, t-SNE, manifold blocked; `mlu_pca_fit` no argument stub kept |
| 3 state machine, export | blocked | directives |

## evaluation, pipelines, datasets (parts `evaluation_pipelines_datasets`)

Rigorous tests still to write: known answer tables against the reference libraries, edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 pipelines, composite transformers | blocked | classes and generics |
| 2 CV splitters, hyperparameter search | subset | unshuffled KFold bounds and train_test_split sizes; the other 14 splitters and searches blocked (closures, floats) |
| 3, 7 metrics | subset | binary confusion, Q16 accuracy, precision, recall, F1; float64 log loss, mse, mae, r2, roc auc (pairwise); multiclass, curves, calibration blocked |
| 8 calibration, inspection | blocked | floats |
| 9 datasets | blocked | bundled data and floats |
