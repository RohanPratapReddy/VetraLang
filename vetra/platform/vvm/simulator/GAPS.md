# simulator: status

| Item | Status | Notes |
| :-- | :-- | :-- |
| worked example of doc 34 | built | four configurations, error walk subset (device lost, out of memory) |
| device to host loss copy, async copy overlap with launches | not built | one copy queue per device, serial |
| steady state, prefetch hints, queue backpressure in the loop | not built | covered by the unit tests of the parts |
