# ml_preprocessing_features: status of the document

Rigorous tests still to write: known answer tables against the reference libraries, edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 scalers | subset | min max in Q16; standard, robust, quantile, power, spline transforms blocked (floats), `mlp_power_transform` stub |
| 1 encoders, discretizers | subset | label encoding, one hot index, uniform bins; target encoders blocked |
| 2 imputation | subset | integer mean; KNN and iterative imputers blocked |
| 3 feature extraction, selection | subset | hashing trick bucket; TF-IDF, patches, selectors blocked (strings, floats) |
| 4 errors, parameter reference | subset | band constants |
