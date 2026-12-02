# __vctrl__ decisions

Choices made where the documents leave one open, each with the reason.

| Id | Decision | Reason |
| :-: | :--- | :--- |
| D1 | The kernel is one self contained module; the other kernels are reached through function pointer ports (supervision hooks, memory controller surfaces) | the older sketches of the kernels import libraries that do not exist and cannot be compiled together; ports keep the controller compilable and testable now and are bound to the real functions when the siblings expose them |
| D2 | All arithmetic is integer fixed point (permille, nanoseconds, giga operations, megabytes per second) | determinism for replay (same inputs, same decisions) and no floating point in Ring-0 |
| D3 | The placement cache key is (function hash, shape bucket) plus the locality signature and the determinism mode | a cached placement must not ignore where the data is; the generation counter drops all entries on events |
| D4 | The decision signature is a 128 bit keyed MAC (SipHash with two keyed instances); tags are compared in constant time | the audit of the first sketch found a multiplicative hash and a non constant time compare |
| D5 | The signal hook receives party * 4096 + signal | one function pointer type serves every party |
| D6 | Budget accounting is released when an eviction order is issued, not when it completes | later decisions see the room at once; reuse of the memory by another tenant still waits for the zeroize order |
| D7 | A reconstructed pool whose usage exceeds its budget first demotes, then grows the budget to what is really held | the controller must never end in a state that violates its own invariants after a crash |
| D8 | Livelock is a heartbeat that keeps coming while the progress counter has not advanced for a window; a party that never reports progress is not subject to it | avoids false positives for parties that do not report progress |
| D9 | Restart windows start at the first restart of a party, not at its registration | the limit counts failures, not age |
| D10 | An unmasked kill and stop act at once; a masked ordinary signal waits; a storm is contained by degrading the sender | the budget is per target, the containment per sender |
| D11 | Packet and wire formats of the SUBMIT, FENCE, EVENT, QUERY, CANCEL and VERIFY commands are executor messages carried on the command bus; the controller packs the commands it issues | the specification lists them as executor packets; the controller only issues residency, compile, scale and launch orders |
| D12 | When the compiler's trap path is hit by the fuzz (exit 137, bounds) it is treated as a controller bug | panic freedom is a requirement of the role |
| I1 | The cross kernel integration test (`tests/vdk/kernels/vctrl/integ`) builds from a scratch tree in which the controller and the pipeline have lost their privilege line | the compiler's lattice (calls between ring zero and the user layer are errors, in both directions, and so is taking an address across it) forbids one program from holding both, so real cross calls can only run without the line; the lattice itself is checked by compiling every module with its line (the bridges bind user layer hooks through function values assigned from user layer code) |
| I2 | The other kernels are bound as parties through bridge modules, the unified memory engine as a daemon party | its hooks have the same shape; it is not one of the three core kernels |
