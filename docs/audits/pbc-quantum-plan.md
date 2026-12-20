# Plan: quantum computing behind pbc, and the std::qc library (2026-12-20)

Status: **plan only, nothing built.** Nothing here has been run. Facts about quantum hardware, formats and algorithms come from knowledge, not from a system tried for this plan; items to check against a reference carry a "verify" mark and are closed in the phase that needs them.

## 0. What is and is not possible (read first)

A quantum computer is not a processor that runs machine code with a different instruction set. Its "program" is a **circuit**: a sequence of gates on qubits, measurements, and classical decisions between them. The physical layer (cryostat, microwave control, lasers, ion traps, readout electronics) cannot be built in software. What can be built, and what this plan builds, is the whole software stack around it:

1. **A virtual quantum computer**: simulators of the quantum state (state vector, density matrix, stabilizer tableau, matrix product state) that run on cpu, gpu and over the fabric; this is the only target that can be tested here, and it is exact.
2. **Compilation**: gate definitions, circuit representation, decomposition into the native gates of a device, qubit placement and routing on a coupling map, scheduling, optimisation, error correction codes and decoders.
3. **Interchange targets**: pbc writes circuits in the standard text forms (OpenQASM, QIR, Quil) the way it already writes PTX for GPUs.
4. **Hardware access**: jobs submitted to real devices through providers over the network (accounts, credentials and queues are the owner's; cannot be tested on this host).
5. **Infrastructure**: a virtual QPU device in the fabric (pool kind `qpu` beside `gpu`), job queue and scheduler, calibration data and noise models, a pulse-level control model, random number and key distribution applications.

What it cannot claim: speed-up over classical code on this host (a simulator costs memory of `2^n` amplitudes, so about 30 qubits at most on a large machine and about 25 comfortably here), or any statement about real devices beyond the models we write from published data. Shor's algorithm on a simulator factors only small numbers; that is a correctness test, not a result.

## 1. Rules this plan keeps

- pbc is the only host boundary. The simulator's gate loops are ordinary compiled code; the quantum lowering is pbc's: compl and the library never write a vendor format or a device protocol by hand outside the writers of section 4.
- Portable names, refusal by name: a target that cannot do an operation (a gate not native, mid-circuit measurement, classical feedback, more qubits than it has) answers with a diagnostic naming the target and the operation, never a silent wrong lowering. Same rule as the E11304 warn-and-trap of the host operations.
- `.vtra` only for every part; no new language until the library proves what the language needs.
- Names: snake_case, no digits, no hyphens, no phase words in any file, function, type or test name under `vetra/` and `tests/`. Format and gate names that contain digits on the outside are written in words inside the code (`qasm_two`, `qasm_three`, `cnot`, `sqrt_not`); the digit form lives only in the text those writers emit and parse. Names of nested modules use dot paths, never flattened (the nesting rule).
- Fast build, rigorous tests last: each phase writes the code and small known-answer tests first; the large cross-checks run at the end of the phase.
- Scratch in `/root/.tmp`, low memory in every job (a 25-qubit state is 512 MiB at 16 bytes an amplitude; test sizes stay at or below 20 qubits except in marked large runs). Reference simulators for cross-checks run in a container, never installed on the host.
- No subagents are started by this plan; no push to `ci/targets/*` before Jan 1.

## 2. What exists today, and the gaps

| Piece | State | Consequence |
|---|---|---|
| `std/science/physics` quantum part | real amplitudes only: X, Z, H, CNOT, probabilities, measurement; "complex amplitudes, rotations, VQE blocked (complex floats)" (`docs/.vetra/std/science/physics/GAPS.md`) | std::qc replaces and extends it; the old functions stay as thin users of the new ones |
| Complex numbers | the registry carries complex rows (VBF operational bytecodes, class for complex numbers) and the builtin table lists `complex` as `complex128` behind the float gate; whether compl compiles complex arithmetic end to end is **not verified** | phase 0 checks it; if not, std::qc starts with its own complex pair type (two floats, operations as functions) and moves to the builtin type when it lands |
| Floats, linear algebra | float types exist; `std/math` linear algebra documents matrices, tensors, decompositions | kron, matrix product, eigen and svd for decompositions reuse them; qubit-sized kernels get their own tight loops |
| GPU path | `$par_for` with `$pool <- "gpu"` writes PTX through `--target=nvptx64`; never run on a GPU (`gpu-par-for-handoff.md`) | simulator gate kernels reuse this path; GPU claims wait for the laptop run |
| Fabric | device inventory, pools, weights, memory budget, job host, shard pool (`vvm/exec/fabric`) | `qpu` joins as a device kind; a distributed state vector uses `shard` |
| Ownership and borrow checking | compl refuses use after move and conflicting borrows | the no-cloning rule (section 5) is expressed with it, not a new checker |
| Text target precedent | translational lowering docs (`docs/platform/vdk/translational`: java, llvm, go) | QASM and QIR writers follow that structure |
| Crypto | `std/crypto` advanced schemes lists post-quantum as a gap | a qc application layer (random, key distribution) links to it later; post-quantum cryptography itself is a crypto task, not a qc task |

## 3. The std::qc library

Location (planned): `vetra/vdk/vre/vlib/stdlib/science/qc/` (nested), document `docs/std/science/std-qc-library.md` in the house format of the other std libraries, plus the `INTERFACES` and `GAPS` files that each std part keeps under `docs/.vetra/std/science/`. The module name is `qc`, imported as `std::qc`; the sub-modules below are nested with dot paths (`qc.gate.rotation`), never flattened.

| Module | Contents |
|---|---|
| `qc.number` | complex type or builtin bridge; amplitude and probability helpers; tolerance rules; seedable random generators (deterministic across runs, the same generator on every target) |
| `qc.gate` | the gate set as data: single qubit (identity, X, Y, Z, H, S, S dagger, T, T dagger, square root of X, phase, rotations about X, Y, Z, the general single qubit unitary), two qubit (controlled X, Y, Z, controlled phase, swap, iswap, controlled rotations, Ising couplings XX, YY, ZZ, echoed cross resonance, Molmer-Sorensen), three qubit (Toffoli, Fredkin), arbitrary controlled and multi-controlled forms, custom unitary from a matrix; `adjoint`, `power`, `control` functors; decompositions (ZYZ Euler angles, controlled-unitary, KAK for two qubits, multi-controlled by ancilla or by phase, Solovay-Kitaev approximation) |
| `qc.circuit` | quantum and classical registers, an operation list (gate, measure, reset, barrier, delay, classical condition, parameterised gate with symbolic parameters and binding), sub-circuits, inverse, repeat, composition, text drawing, equality up to global phase for small sizes |
| `qc.state` | state vector, density matrix, stabilizer tableau, matrix product state; creation, norm, fidelity, partial trace, entanglement entropy, expectation values of Pauli strings |
| `qc.sim` | engines over those states: apply gate with the stride-and-mask loop, controlled gates by mask, measurement with collapse, sampling many shots without recomputing, gate fusion, memory budget through `$vmem`, gpu and sharded engines (phase 7), noise insertion hooks |
| `qc.noise` | channels as Kraus operators: bit flip, phase flip, depolarising, amplitude and phase damping, thermal relaxation, readout error matrices, crosstalk as a correlated channel; noise models built from a device description; trajectory (Monte Carlo) and density matrix application |
| `qc.transpile` | passes in a pipeline: unroll to a basis, merge adjacent single qubit gates, cancel inverse pairs, commute through, layout on a coupling map, routing with swaps (a look-ahead heuristic first, optimal for tiny circuits as a check), schedule as soon or as late as possible with gate durations, check native gate set and connectivity; equivalence check against the input for up to about 12 qubits by comparing unitaries up to global phase |
| `qc.device` | device description as data: qubit count, coupling map, native gates, durations, error rates, supports mid-circuit measurement and feedback, calibration time stamp; profile loader (profiles are data files, never hard-coded vendor numbers); the virtual device that wraps a simulator |
| `qc.format` | readers and writers: OpenQASM two and three (subset first, then control flow and classical types), QIR text (through the LLVM text writer), Quil, JSON circuit, and the VBF container form of a circuit for exchange between tools |
| `qc.algorithm` | Deutsch-Jozsa, Bernstein-Vazirani, Simon, teleportation, superdense coding, Grover with oracle builders, quantum Fourier transform and its inverse, phase estimation, Shor period finding with modular arithmetic circuits, amplitude estimation, HHL in a small form |
| `qc.variational` | parameter-shift and finite-difference gradients, VQE with ansatz builders (hardware efficient, UCC form), QAOA for MaxCut and general cost Hamiltonians, classical optimisers (SPSA, Nelder-Mead, COBYLA, Adam) reusing `std/math` where present |
| `qc.qec` | repetition code, Steane code, surface code lattice and stabiliser schedule; syndrome extraction circuits; decoders: lookup table, minimum weight matching (own implementation), union find; logical error rate by sampling under a noise model |
| `qc.provider` | job model (submit, status, cancel, result), shots, queue position; one writer module per provider family built on `qc.format` and `std/net` (IBM runtime, IonQ, Rigetti, AWS Braket, Azure Quantum; verify the current API of each at the time of writing); credentials only through the secrets library, never in a source or a log |
| `qc.pulse` | waveform shapes (Gaussian, DRAG, square), a schedule of channels, a transmon-style two level or three level Hamiltonian solved with the Lindblad step already in `physics_float`, calibration experiments (Rabi, Ramsey, T1, T2) run against the model |
| `qc.runtime` | the job queue, scheduler and resource manager for the virtual QPU; calibration loop; result store; the device entry for the fabric |
| `qc.apps` | quantum random numbers from measurement, BB84 key distribution as a protocol simulation with an eavesdropper model, entanglement distribution demo |
| `qc.chemistry` | fermion to qubit mappings (Jordan-Wigner, Bravyi-Kitaev), Hamiltonians from integral tables as data; small molecules as known-answer tests (hydrogen) |

Data representation: amplitudes are `complex` pairs of 32 or 64 bit floats (a choice per state, both supported, 64 bit default); a state of `n` qubits is `2^n` amplitudes in one buffer, little-endian qubit order (qubit zero is the lowest bit of the index; fixed once, documented, and the format readers convert at the boundary since libraries differ). Density matrix is `4^n`. The stabiliser tableau is `2n` rows of `2n + 1` bits, packed.

Simulation cost rules the library states and enforces: a state allocation that does not fit the memory budget is refused by name with the number of qubits and bytes; with a `$vmem` tier available it spills (slow, flagged); over a shard pool it splits on the highest qubits; a gate on a split qubit pays an exchange (section 6).

## 4. The pbc side: lowering circuits

### 4.1 Levels, each usable without the next

- **Level 0, library only.** A program builds a `qc.circuit` and runs it on a `qc.sim` engine. No compiler change. This is where phases 1 to 5 live and where correctness is settled.
- **Level 1, a source form.** A block form in compl, written as a rewrite in `compl/bytecode/sugar.vtra` the way `$par_for` is, that builds the same circuit calls from readable code: a quantum register declaration, gate calls, measurement into a classical value, `$adjoint` and `$controlled` applied to a function body. Output is calls into `qc`; no new VIR. Syntax is decided in phase 6 after the library has shown which calls are repeated.
- **Level 2, quantum operations in VIR.** A new VIR operation class **quantum** (a free class byte value in the VBF class space, registered through the existing registry files `registry/words.vcf` and `operational-bytecodes.vcf`), with operations: allocate qubits, release (only in a known state, section 5), gate (name or matrix handle, target qubits, parameters), controlled form, measure, reset, barrier, classical condition on a prior measurement. The reader keeps them as operations, so pbc can: (a) lower to a simulator call sequence, (b) fuse gates and cancel pairs at compile time before any lowering, (c) write a circuit text, (d) refuse by name what a target cannot do.

### 4.2 Targets

Target names follow the existing style (`nvptx64`, `amdgcn`, `spirv`); version digits are written as words in code.

| Target name | What pbc writes | Runs where |
|---|---|---|
| (any machine target) | the quantum operations lowered to simulator calls (state vector engine linked into the program) | every target pbc has |
| `nvptx64`, `amdgcn`, `spirv` | the gate loop of a fused gate block as a kernel entry, launched by the same launcher as `$par_for` | gpu pool; unverified until the laptop run |
| `openqasm` (versions two and three, by a flag) | text circuit; classical control as `if` and loops for version three; refuses what the version cannot express | any provider or reference tool that reads it |
| `qir` | LLVM text with the quantum intrinsics of the Quantum Intermediate Representation profile (verify the profile and intrinsic names against the specification at the time); built on the LLVM text lowering | tools that consume it |
| `quil` | text for Quil devices (verify scope) | Rigetti-style stacks |
| `qpu_job` | a provider-neutral job file (circuit, shots, device name, parameters) the `qc.provider` library submits; written, not executed, by pbc | `qc.provider` |

A target that has the circuit but not the quantum register size, a gate outside its native set, or feedback it lacks is refused by name; a `transpile` step in the library, or an explicit `--basis` and `--coupling` choice at build time (read from a device description file), brings the circuit into line first. pbc does not route qubits by default: routing is a library pass, and pbc checks the result against the description.

### 4.3 Target facts for quantum devices

Added to the target facts as data, like the processor facts: qubit count, native gate names, coupling pairs, maximum shots, supports measure in the middle, supports reset, supports feedback, supports parameter binding after compile. Read from the device description of `qc.device` so one file serves both the library and pbc.

### 4.4 Diagnostics

New diagnostic codes in compl and pbc, allocated from the next free block when the phase starts (not guessed now): gate not native on target, unsupported feedback, register larger than the device, qubit used after release, measurement result used before measurement, uncompute not provable. Each names the operation and the target. Tests in the form already used (`name.err` with the text).

## 5. Language rules that follow from the physics

- **No cloning.** A qubit value is a move-only value: using it after a move or copying it is a compile error through the existing ownership checker, with a message that says "qubits cannot be copied". Borrow forms give a gate temporary access to a qubit without moving it.
- **Measurement.** Measuring a qubit gives a classical value; whether it also consumes the qubit is a decision for the owner (section 9). The classical result is an ordinary value and may be read only after the measurement in program order.
- **Release.** A qubit released to the pool must be in a known basis state; the compiler accepts this only after a measurement, a reset, or for ancillas inside a block that provably uncomputes them. The check is conservative; when it cannot prove, it refuses and says so (never silently releases).
- **Reversible blocks.** A function marked as reversible (only gates, no measurement, no classical state change) has an automatic adjoint and a controlled form. The checker verifies the marker.
- **Classical control.** A branch on a measured value is allowed where the target has feedback; the simulator always has it.

## 6. Simulation engines and scale

| Engine | State size | Good for | Not for |
|---|---|---|---|
| state vector | `2^n` amplitudes | exact general circuits, up to about 25 qubits here | many qubits |
| density matrix | `4^n` | noise exact, up to about 12 qubits | many qubits |
| stabiliser tableau | `n^2` bits | circuits of Clifford gates only, thousands of qubits, error correction | T gates |
| matrix product state | bond dimension bound | low entanglement, tens to hundreds of qubits | highly entangled circuits |
| trajectories | a state vector per shot | noise with state vector memory | exact distributions |

- **Gate application.** Single qubit: for every pair of indices that differ in the target bit, a two by two multiply; controlled gate: only indices with all control bits set; loops are written once with a stride and a mask, then specialised (X, Z, H, phase, CNOT) for speed; fusion merges runs of single qubit gates and small blocks into one matrix before applying.
- **Parallel.** The pair loop is data parallel: `$par_for` on cpu threads, then the gpu path; results must be bit-identical to the serial loop for the same seed and order, or the tolerance stated.
- **Sharded.** `k` highest qubits choose the shard; gates on lower qubits are local; a gate on a high qubit swaps pairs of shards through the fabric (a remote exchange step) or first swaps the qubit to a low position in a batch; the planner groups gates to minimise swaps. Shard exchange is the one place the library relies on `$pool <- "shard"`.
- **Memory.** `$vmem` tiers for spilling, memory budget refusal by name, and a reaper entry so an abandoned simulation frees its state.

## 7. Phases

Each phase ends with: small tests pass, the document and the gap list are updated, one commit per step, nothing pushed to `ci/targets/*` before Jan 1. The big cross-checks run once at the end of the phase.

| Phase | Work | Exit |
|---|---|---|
| 0 | Decisions of section 9 answered. Verify the complex type end to end (add, multiply, conjugate, compare, store in a list, pass to a function, exponential of an imaginary number); verify float formatting is deterministic. Write the library document and the interfaces list in the house format. | complex status known; documents exist |
| 1 | `qc.number` and `qc.gate`: complex support, the gate matrices as data, unitary checks, adjoint and power, rotations, ZYZ decomposition | every gate unitary within tolerance; gate identities hold (HXH is Z, S squared is Z, T to the eighth is identity, rotation by two pi is minus identity) |
| 2 | `qc.state` state vector, `qc.circuit`, `qc.sim` serial engine, measurement and sampling, Pauli expectation | Bell, GHZ, quantum Fourier transform and Grover on small registers match the analytic result; norm kept; the same seed gives the same shots |
| 3 | `qc.format`: OpenQASM two then three, JSON; the round trip; error messages with line and column | read of reference circuits, write then read gives an equal circuit; parser fuzz clean |
| 4 | `qc.device`, `qc.transpile`: unroll, merge, cancel, layout, routing, schedule, equivalence check | transpiled circuits equal the input for every test circuit up to twelve qubits, and respect the coupling map |
| 5 | `qc.state` density matrix, stabiliser tableau, matrix product state; `qc.noise` | stabiliser agrees with the state vector on random Clifford circuits; noise channels trace preserving; density matrix agrees with trajectory average within sampling error |
| 6 | pbc and compl: the quantum VIR class, the `openqasm` and `qpu_job` targets, simulator lowering, gate fusion in pbc, the source form, the no-cloning and release checks | a program written in the source form compiles to a native binary that runs the simulation, to a QASM file the library parses back to the same circuit, and a wrong program is refused with the named diagnostic; QIR writer second |
| 7 | gpu kernels through the `par_for` path and the sharded engine | results equal the serial engine; gpu verification waits for the laptop run; shard run on this host with cpu workers |
| 8 | `qc.algorithm` and `qc.variational` | each algorithm gives its known result: Grover finds the marked element with the predicted probability, phase estimation recovers a known phase, Shor factors small numbers, VQE on the hydrogen model reaches the known ground energy within the tolerance |
| 9 | `qc.qec`: repetition, Steane, surface code, three decoders | logical error rate falls with code distance below a threshold under a stated noise model; decoder results agree with a reference decoder on the same syndromes |
| 10 | `qc.provider`, `qc.runtime`, the `qpu` device kind in the fabric, credentials by the secrets library | a job runs on the virtual QPU through the full queue; provider writers produce requests checked against recorded examples (no live call without owner's credentials) |
| 11 | `qc.pulse`, `qc.apps`, `qc.chemistry` | calibration experiments recover the model's parameters; BB84 detects an eavesdropper at the expected rate; hydrogen Hamiltonian matches tabulated energies |
| 12 | QIR and Quil writers complete; tooling: a `vetra` command surface for circuit run, transpile and draw (only after the owner agrees on names) | writers pass the format checks |

Order rationale: the library is useful and fully checkable by phase 4 without any compiler change; pbc work in phase 6 is then driven by how the library is used, not by guesses; gpu and shard come after the serial engine is trusted.

## 8. Verification

- **Known answer tables.** Gates, standard states, standard algorithms. Stored as data files beside the tests, produced once by reference simulators run in a container (a Python quantum library in a container is acceptable as an oracle; its output is committed as data, the dependency is not).
- **Property tests.** Every gate unitary, norm preserved after any circuit, adjoint undoes a circuit, controlled gate equals its block matrix, measurement probabilities sum to one, a measured state is a basis state, sampling frequencies within a chi-square bound for a fixed seed, transpile equivalence, parser round trip.
- **Differential tests.** Stabiliser against state vector on random Clifford circuits; density matrix against trajectories; sharded against serial; gpu against cpu.
- **Fuzzing.** The QASM and JSON readers with the same mutation driver as the front-end fuzzer: no crash, no hang, no unbounded allocation.
- **Resource tests.** Peak memory and time per qubit count recorded in a table in the library document so a regression is visible; allocation over budget refused by name.
- **Compiler tests.** Language and target cases in the existing forms: `.vtra` with `.rc`, `.err` for refusals (no cloning, use after release, gate not native), `.out` for text emitted by the writers.
- **No hardware claims** without a recorded run on that hardware.

## 9. Decisions for the owner

1. **Amplitude precision**: default 64 bit floats per component (16 bytes an amplitude), 32 bit optional; or 32 bit default for reach.
2. **Complex type**: wait for the builtin `complex128` to work end to end, or begin with a library pair type and migrate.
3. **Measurement**: does measuring consume the qubit (affine, safer) or leave it in the measured state (matches the physics and the existing gate libraries)?
4. **Source form**: decide after phase 4 whether a block form in compl is wanted at all, or the library API is enough; the VIR class in phase 6 is needed only if pbc is to fuse and write circuits from source.
5. **Qubit order**: qubit zero as the lowest index bit (proposed, common in simulators), or highest (common in textbooks).
6. **Providers**: which of IBM, IonQ, Rigetti, Braket and Azure to write first, and who supplies credentials and a test account.
7. **Target spelling**: `openqasm` with a version flag (proposed) or separate target names for each version.
8. **Scope of infrastructure**: whether `qc.pulse` and `qc.chemistry` are in this program of work or a later one.
9. **Existing physics quantum part**: replace it by `qc` calls (proposed) or keep it unchanged beside it.

## 10. Risks

- The complex type may not be solid; every other phase depends on it. Phase 0 settles it before work.
- Memory: a 25-qubit complex128 state is 512 MiB, 30 qubits is 16 GiB; large tests must be marked and kept out of the default run.
- Provider interfaces change often; writers are checked against recorded examples and carry the verified date; a live run is the owner's.
- Convention mismatches (qubit order, sign of rotations, global phase) are the usual source of wrong answers against reference tools; fixed in phase 0 and tested in phase 1 with tables from the oracle.
- A source form added too early can freeze the wrong syntax; hence the decision in phase 4 after the library is in use.
- Scope: this is a large program of work. The phases are ordered so that each one leaves something that works and is tested; the plan can stop after any phase.
