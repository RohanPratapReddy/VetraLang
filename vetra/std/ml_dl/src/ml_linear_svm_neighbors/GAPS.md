# ml_linear_svm_neighbors: status of the document

Rigorous tests still to write: known answer tables against the reference libraries, edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 OLS, Ridge, Lasso, ElasticNet, LARS, OMP | subset | one feature integer least squares in Q16; the rest blocked (float gate, linear algebra), `mll_fit_float` stub |
| 2 logistic, SGD, GLM, isotonic | subset | perceptron step and linear decision; others blocked (floats) |
| 2 SVM, kernel ridge, kernel approximation | blocked | floats |
| 3 neighbors | subset | one dimensional nearest lookup; KD and ball trees blocked |
| 3 naive Bayes, LDA, GP, cross decomposition | blocked | floats |
