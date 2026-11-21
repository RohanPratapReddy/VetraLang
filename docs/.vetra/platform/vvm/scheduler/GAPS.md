# scheduler: status

| Section | Status | Notes |
| :-- | :-- | :-- |
| 1 work item model, 2 cost model, 4 placement, 5 balance, 7 locality, 9 fallback, 11 determinism | subset | integer model; steps 1 to 6 in vctrl |
| 6 profile tuning, 8 thermal budget beyond the derate and floor, 10 autograd, 12 serving | not built | no feedback loop; no power cap |
| capability descriptor | subset | no 128 byte encoding; floats of the doc are integers |
| numeric target ids | pending | named constants in routing/ids |
| decision authority | changed | `__vctrl__` decides, `__pipeline__` and `__vetragot__` consume; only vctrl needs adjusting when the docs land |
