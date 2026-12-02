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
| I3 | Lane and rate classes of the waitlist kernel are sampled through a port and kept as a view with hysteresis (3 hot ticks in, 6 cool ticks out for a lane; 2 in, 4 out for a rate class); thresholds follow the traffic controller block (0.85 high, 0.40 low) | decisions must not flap when the pipeline's numbers jitter |
| I4 | The lane gate never sheds the critical lane, never an item past the starvation bound; shed items follow the configured action (throttle, pause, drop, reroute) | the user's rule that the traffic controller never starves anything |
| I5 | A collective is a list of rounds of copy steps; the strict determinism modes take the canonical tree in rank order and a fixed root | the reduction order never depends on costs or load |
| I6 | A device loss in a running collective restarts it from the first round on the survivors (reductions are not idempotent half way); steps of the old attempt are refused as stale | correctness over speed |
| I7 | The fast control word: a controller bit in CTRL_MASK, the epoch tag filter, descriptors and chain table registered by ring zero; epoch bump and lockdown only for ring zero callers; a user word reaches ring zero only by a registered chain | std-interrupts library 10.0 and 10.0.1 |
| I8 | The controller side of the engine's adapters (events, orders, grants, heartbeat) is published by ring zero code into the engine's variables | a function value of ring zero code may only be taken by ring zero code |
| I9 | The fabric talks to the controller through the user layer handle in `port.vtra` and the entry that `vctrl_boot` publishes | `fabric.vtra` cannot call ring zero; the file itself does not compile on the current compiler because of other kernels |
| I10 | The state record is split in `CtlX` and a second counter record | one type holds at most 96 fields |
| I11 | An extent number that was never aliased resolves to the handle with the same number in the offset table's controller module | behaviour of `__vetragot__` (`alias_get`); the integration test aliases every extent it uses; reported to the owner of that module |

