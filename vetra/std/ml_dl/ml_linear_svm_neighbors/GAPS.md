# ml_linear_svm_neighbors: status of the document

Rigorous tests still to write: known answer tables against the reference libraries (the smoke cases check an independent host oracle of the same algorithm), edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 OLS, Ridge, Lasso, ElasticNet | subset | multi feature OLS and Ridge (Gauss-Jordan), Lasso and ElasticNet by coordinate descent, one feature integer OLS kept; LARS, OMP blocked |
| 2 logistic, SGD, GLM, isotonic | subset | binary L2 logistic by Newton, perceptron step; multinomial, SGD, GLM, isotonic blocked |
| 2 SVM, kernel ridge, kernel approximation | subset | binary SVM by simple SMO (linear and RBF); other kernels, multiclass, kernel ridge blocked |
| 3 neighbors | subset | brute force KNN classify and regress, one dimensional integer lookup; KD and ball trees blocked |
| 3 naive Bayes, LDA, GP, cross decomposition | subset | Gaussian naive Bayes, LDA (shared covariance); GP, QDA, cross decomposition blocked; `mll_fit_float` no argument stub kept |
