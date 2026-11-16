# ml_preprocessing_features: status of the document

Rigorous tests still to write: known answer tables against the reference libraries (the smoke cases check an independent host oracle of the same algorithm), edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 scalers | subset | min max (Q16 and float64), standard, robust, Yeo-Johnson power transform with maximum likelihood lambda; quantile, spline, Box-Cox blocked; `mlp_power_transform` no argument stub kept |
| 1 encoders, discretizers | subset | label encoding, one hot index, uniform bins; target encoders blocked |
| 2 imputation | subset | integer mean; float mean, median, most frequent; KNN and iterative imputers blocked |
| 3 feature extraction, selection | subset | hashing trick bucket; TF-IDF on a count matrix; tokenising vectorizers, patches, selectors blocked (strings) |
| 4 errors, parameter reference | subset | band constants |
