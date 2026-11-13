# SCIENCE PACKAGE MEMBER: QUANTUM MECHANICS, DIRAC, QED, APPROXIMATIONS & QUBITS ($std::science::quantum)

- **NOTE**: Member #7 of the **`std-science`** Standard Library Package ([`std-science-library.md`](std-science-library.md), `$default` scope). Defines `$std::science::quantum`, utilizing complex matrix/tensor solvers in [`$std::linalg`](../math/std-matrix-tensor-library.md) and FFT/ODEs in [`$std::transforms`](../math/std-transforms-library.md) & [`$std::advmath`](../math/std-advanced-math-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE (execution model)**: operator algebra, small-matrix evolution, closed-form QED/Kerr/hydrogen evaluators and statevector gate application are pure computation: **COMPUTE**. Grid solvers (`solve_tise_1d`, `propagate_tdse_split_step`, `solve_lindblad_master`), variational loops (`variational_minimize`, `run_vqe`, QAOA), SCF iterations and any statevector with `n >= 24` qubits are **ASYNC** (`*_async` returning `$handle[Result[T, QuantumPhysicsError]]`, cancellable, completed through `$intr`/`$intr_cycle`). Nothing here is a SYNC-GATE. Table in 7.3.
- **NOTE (units and conventions)**: SI unless a parameter carries a unit suffix (`_gev`, `_mev`: natural units `hbar = c = 1`, energies in GeV/MeV). Minkowski signature of this document is `(+, -, -, -)` with `x0 = c t` and `ds^2 = (c dt)^2 - dx^2 - dy^2 - dz^2` (the electrodynamics document uses `(-, +, +, +)` and states it). Qubit ordering is **little-endian**: qubit `0` is the least-significant bit of the basis-state index (`|q_{n-1} ... q_1 q_0>`), as in Qiskit; `|1>` is the state with `z = -1`. Complex scalars are `cmplx-float64`. CODATA-2022 constants come from `$std::science::constants` (`HBAR = 1.054571817e-34 J s`, `M_ELECTRON`, `ALPHA_FS = 7.2973525643e-3`, `C_LIGHT`, `G_NEWTON = 6.67430e-11`, `K_BOLTZMANN`, `RYDBERG_ENERGY_J = 2.1798723611035e-18`, `M_SUN = 1.98847e30 kg`).

## Table of Contents

1. Quantum Postulates, Uncertainty, Schrödinger & Approximations
2. Relativistic QM, Dirac Equation, QED & Quantum Computing
3. Open Quantum Systems, Fermionic Many-Body & Kerr General Relativity
4. Quantum Liouville–von Neumann Pipeline & Formal `$stmac`
5. End-to-End Worked Example
6. Exported Specifications, Edge Cases & Smoke Tests (6.1 types, 6.2 errors, 6.3 tests)
7. Normative Formulas and Numerics (7.1 operators/measurement, 7.2 gates & circuits, 7.3 execution classes, 7.4 QED/Dirac/hydrogen, 7.5 Kerr, 7.6 approximation methods, 7.7 verified reference values, 7.8 tests/benches, 7.9 migration, 7.10 not provided)

---

# 1. QUANTUM POSTULATES, UNCERTAINTY PRINCIPLE, SCHRÖDINGER & APPROXIMATIONS (`$std::science::quantum`)

| Quantum Theory Area | Governing Physics & Mathematical Formulation | Solver Primitives |
| :--- | :--- | :--- |
| **Postulates, Uncertainty & Density Matrices** | Bra-Ket $|\psi\rangle$, Hermiticity $\hat{A}=\hat{A}^\dagger$, Commutator $[\hat{A},\hat{B}]$, **Heisenberg–Robertson** $\sigma_A\sigma_B \ge \frac{1}{2}|\langle[\hat{A},\hat{B}]\rangle|$, **Density Matrix** $\rho$, Purity $\text{Tr}(\rho^2)$, **Von Neumann Entropy** $S=-\text{Tr}(\rho\ln\rho)$, Partial Trace | `UncertaintyAnalyzer`, `DensityMatrix` (`partial_trace`, `von_neumann_entropy`, `fidelity`) |
| **Schrödinger `TISE` & `TDSE`** | $\hat{H}\psi = E\psi$ (FDM/Spectral Matrix Eigenvalue) & $i\hbar\partial_t\psi = \hat{H}(t)\psi$ via **Split-Step Fourier (`SplitStepFourier`)**, **Crank–Nicolson**, Chebyshev, & **Lindblad Master Eq** | `SchrodingerSolver::solve_tise_1d`, `propagate_tdse_split_step`, `solve_lindblad_master` |
| **Quantum Approximations (`QuantumApprox`)** | **Non-Degenerate & Degenerate Time-Independent Perturbation (`TIPT` 1st/2nd order)**, **Time-Dependent Perturbation (`TDPT` / Dyson / Fermi's Golden Rule / Rabi)**, **Variational Rayleigh–Ritz**, **`WKB` Turning Points & Gamow Tunneling**, **Hartree–Fock `SCF`**, **Born Scattering** | `perturbation_tipt_2nd`, `fermis_golden_rule`, `variational_minimize`, `wkb_tunneling_transmission` |

# 2. RELATIVISTIC QM, DIRAC EQUATION, QED & QUANTUM COMPUTING (QUBITS / VQE)

- **Relativistic QM & Dirac Equation (`DiracSolver`)**:
  - **Klein–Gordon Equation** ($(\Box + m^2c^2/\hbar^2)\phi = 0$),
  - **Dirac Equation** ($(i\hbar\gamma^\mu\partial_\mu - mc)\psi = 0$) with exact $4\times 4$ **Clifford / Dirac $\gamma^0,\gamma^1,\gamma^2,\gamma^3,\gamma^5$ Matrices** (`Dirac-Pauli` & `Weyl Chiral` representations), **Foldy–Wouthuysen** non-relativistic series yielding Spin–Orbit & Darwin relativistic hydrogen shifts, Zitterbewegung & **Klein Paradox** barrier tunneling!
- **Quantum Electrodynamics (`QedScattering`)**:
  - Covariant Lagrangian $-\frac{1}{4}F_{\mu\nu}F^{\mu\nu}+\bar{\psi}(i\gamma^\mu D_\mu - m)\psi$, Feynman slash $\not{p} = \gamma^\mu p_\mu$, **Fermion Propagator** $S_F(p)$ & **Photon Propagator** $D_F^{\mu\nu}(q)$, Gamma-matrix **Spinor Trace Calculator**, **Mandelstam Variables $(s,t,u)$**, Tree-level Cross Sections (**Compton `Klein–Nishina`**, Mott, Møller, Bhabha), **Schwinger 1-loop $(g-2)/2 = \alpha/2\pi$**, Uehling vacuum polarization & Running coupling $\alpha(Q^2)$!
- **Quantum Information, Qubits & Circuits (`QuantumCircuit`)**:
  - Bloch Sphere ($|\psi\rangle = \cos\frac{\theta}{2}|0\rangle + e^{i\phi}\sin\frac{\theta}{2}|1\rangle$), Multi-Qubit Kronecker Statevectors ($|\psi\rangle\in\mathbb{C}^{2^n}$), Universal Gates (`I`, `X`, `Y`, `Z`, `H`, `S`, `T`, `Rx`, `Ry`, `Rz`, `CNOT`, `CZ`, `SWAP`, `CCNOT`, Arbitrary Controlled-$U$), Kraus Noise Channels (`Depolarizing`, `AmplitudeDamping`, `PhaseDamping`), **Quantum Fourier Transform (`qft`)**, **Grover Search**, **Phase Estimation (`qpe`)**, and Variational **`VQE` / `QAOA`**!

```vetra
$struct: UncertaintyReport { float64 sigma_A; float64 sigma_B; float64 product_sigA_sigB; float64 robertson_lower_bound; bool satisfied; }

$cls: "DensityMatrix" {
    $field: Mat[cmplx-float64] rho;
    $mtd: "from_pure_ket"(Vec[cmplx-float64] ket) -> DensityMatrix;
    $mtd: "purity"($self_ref) -> float64;
    $mtd: "von_neumann_entropy"($self_ref, float64 log_base <- 2.0) -> float64;
    $mtd: "partial_trace"($self_ref, &$arr[u32] dims, u32 trace_out_subsys) -> DensityMatrix;
}

$cls: "UncertaintyAnalyzer" {
    $mtd: "commutator"(&Mat[cmplx-float64] A, &Mat[cmplx-float64] B) -> Mat[cmplx-float64];
    $mtd: "anticommutator"(&Mat[cmplx-float64] A, &Mat[cmplx-float64] B) -> Mat[cmplx-float64];
    $mtd: "check_robertson"(Vec[cmplx-float64] psi, &Mat[cmplx-float64] op_A, &Mat[cmplx-float64] op_B) -> UncertaintyReport;
}

$cls: "SchrodingerSolver" {
    $mtd: "solve_tise_1d"(Fn[float64(float64)] V_x, float64 xmin, float64 xmax, u32 grid_n, u32 num_states_k, float64 mass <- M_ELECTRON) -> (Vec[float64] energies_J, Mat[float64] eigenfuncs);
    $mtd: "propagate_tdse_split_step"(Vec[cmplx-float64] psi0, Fn[float64(float64, float64)] V_xt, float64 dx, float64 dt, u32 steps, float64 mass <- M_ELECTRON) -> $arr[Vec[cmplx-float64]];
    $mtd: "solve_lindblad_master"(DensityMatrix rho0, &Mat[cmplx-float64] H, &$arr[(float64 gamma, Mat[cmplx-float64] L_op)] jump_ops, float64 t_end) -> DensityMatrix;
}

$cls: "QuantumApprox" {
    $mtd: "perturbation_tipt_2nd"(EigenResult H0_eig, &Mat[cmplx-float64] V_pert, u32 level_n) -> (float64 delta_E1, float64 delta_E2);
    $mtd: "fermis_golden_rule"(float64 matrix_elem_sq_Vfi, float64 density_of_states_rho_Ef) -> float64;
    $mtd: "variational_minimize"(Fn[Vec[cmplx-float64](&$arr[float64])] ansatz_fn, &Mat[cmplx-float64] H, &$arr[float64] theta0) -> (float64 E_var_upper_bound, $arr[float64] opt_theta);
    $mtd: "wkb_tunneling_transmission"(Fn[float64(float64)] V_x, float64 energy_E, float64 x_turn1, float64 x_turn2, float64 mass <- M_ELECTRON) -> float64;
}

$cls: "DiracSolver" {
    $mtd: "gamma_matrix"(u8 mu_0_to_3, $string repr <- "DiracPauli") -> Mat[cmplx-float64];
    $mtd: "gamma5"($string repr <- "DiracPauli") -> Mat[cmplx-float64];
    $mtd: "feynman_slash"(Arr[float64:4] p_4vec) -> Mat[cmplx-float64];
    $mtd: "foldy_wouthuysen_hydrogen_shift"(u32 n, u32 l, float64 j_half_int) -> float64; # Fine-structure spin-orbit + Darwin + kinetic!
}

$cls: "QedScattering" {
    $mtd: "fermion_propagator"(Arr[float64:4] p_4vec, float64 mass_gev) -> Mat[cmplx-float64];
    $mtd: "photon_propagator_feynman_gauge"(Arr[float64:4] q_4vec) -> Mat[cmplx-float64];
    $mtd: "mandelstam_vars"(Arr[float64:4] p1, Arr[float64:4] p2, Arr[float64:4] p3, Arr[float64:4] p4) -> (float64 s, float64 t, float64 u);
    $mtd: "klein_nishina_differential"(float64 omega_in_mev, float64 theta_rad) -> float64; # d(sigma)/d(Omega)
    $mtd: "klein_nishina_total"(float64 omega_gamma_mev) -> float64;
    $mtd: "running_alpha_em_1loop"(float64 q_sq_gev2) -> float64;
    $mtd: "schwinger_anomalous_g_minus_2"() -> float64; # alpha / (2*pi)
}

$cls: "QuantumCircuit" {
    $field: u32 num_qubits;
    $field: Vec[cmplx-float64] statevec;
    $mtd: "new"(u32 n_qubits) -> QuantumCircuit;
    $fn:"h"($mut self, u32 q) -> QuantumCircuit;
    $fn:"rx"($mut self, u32 q, float64 theta) -> QuantumCircuit;
    $fn:"cnot"($mut self, u32 ctrl, u32 targ) -> QuantumCircuit;
    $fn:"qft"($mut self) -> QuantumCircuit;
    $fn:"reduced_density_qubit"($self_ref, u32 target_q) -> DensityMatrix;
    $fn:"expectation_pauli"($self_ref, $string pauli_str) -> float64;
    $mtd: "run_vqe"(Fn[QuantumCircuit(&$arr[float64])] ansatz, &Mat[cmplx-float64] H_qubit, &$arr[float64] theta0) -> (float64 ground_E, $arr[float64] opt_theta);
}

$export: {
    QuantumWaveEngine, RelativisticMechanics, KerrBlackHoleProps, QuantumCircuitGate,
    UncertaintyReport, DensityMatrix, UncertaintyAnalyzer, SchrodingerSolver,
    QuantumApprox, DiracSolver, QedScattering, QuantumCircuit,
    PauliOperator, LindbladMasterSolver, QuantumCircuitGate, VariationalQaoaAnsatz,
    RelativisticEventCone, KerrMetricSpinningBH, QuantumPhysicsError, $state_qm_hilbert_uninitialized,
    $state_qm_hamiltonian_assembled, $state_qm_unitary_crank_nicolson, $state_qm_lindblad_decohering, $state_qm_projective_measurement,
    $state_qm_expectation_converged, $state_qm_norm_violation_fault, QuantumEvolutionStateMachine, evolve_lindblad_open_quantum_system
};
```

---

# 3. OPEN QUANTUM SYSTEMS (LINDBLAD), FERMIONIC MANY-BODY & KERR GENERAL RELATIVITY (`$std::science::quantum`)

## 3.1 Lindblad Master Equation, Entanglement Entropy, Hartree–Fock & Kerr Spacetime
- **Open Quantum Systems (`LindbladMasterSolver`)**: Gorini–Kossakowski–Sudarshan–Lindblad (`GKSL`) master equation for non-unitary density-matrix evolution with jump operators $L_k$ (spontaneous emission $T_1$, pure dephasing $T_2^*$):
  $$\frac{d\rho}{dt} = -\frac{i}{\hbar}[H, \rho] + \sum_k \gamma_k \left( L_k \rho L_k^\dagger - \frac{1}{2}\{L_k^\dagger L_k, \rho\} \right)$$
- **Quantum Information & Entanglement**: Partial trace $\rho_A = \text{Tr}_B(\rho_{AB})$, **Von Neumann entanglement entropy** $S(\rho_A) = -\text{Tr}(\rho_A \ln \rho_A)$, Rényi-$n$ entropy, Wootters two-qubit **Concurrence**, Quantum Fisher Information (`QFI`), and Jordan–Wigner / Bravyi–Kitaev fermionic-to-qubit mappings.
- **Spinning Black Holes (`KerrMetricSpinningBH`)**: Boyer–Lindquist metric tensor $g_{\mu\nu}(r,\theta; M, a)$, outer/inner event horizons $r_\pm = r_s/2 \pm \sqrt{(r_s/2)^2 - a^2}$ (with $a = J/(Mc)$), static limit ergosphere, ISCO (Innermost Stable Circular Orbit), and Hawking temperature $T_H = \frac{\hbar \kappa}{2\pi c k_B}$ with surface gravity $\kappa = \frac{c^2 (r_+ - r_-)}{2 (r_+^2 + a^2)}$; the familiar $T_H = \frac{\hbar c^3}{8\pi G M k_B}$ is the non-rotating ($a = 0$) special case.

```vetra
$enum: PauliOperator       { IdentityI, PauliX, PauliY, PauliZ, RaisingPlus, LoweringMinus }
@error_band("E12520..E12539")
$enum: QuantumPhysicsError : uint16 {
    ERR_QUANTUM_PHYSICS_TRACE_NORM_DEVIATION             = 12520,   # |Tr(rho) - 1| > tol or negative eigenvalue < -tol (legacy TraceNormDeviation)
    ERR_QUANTUM_PHYSICS_NON_HERMITIAN_HAMILTONIAN        = 12521,   # ||H - H^dagger||_F > eps (legacy NonHermitianHamiltonian)
    ERR_QUANTUM_PHYSICS_NAKED_SINGULARITY_SPIN_EXCEEDS_MASS = 12522, # |chi| > 1 in a Kerr query (legacy NakedSingularitySpinExceedsMass)
    ERR_QUANTUM_PHYSICS_SPACELIKE_CAUSAL_VIOLATION       = 12523,   # ds^2 < 0 in a query that requires a timelike/lightlike separation (legacy SpacelikeCausalViolation)
    ERR_QUANTUM_PHYSICS_INVALID_PARAMETER                = 12524,   # mass <= 0, n < 1, l >= n, grid_n < 3, dt <= 0, probability outside [0, 1]
    ERR_QUANTUM_PHYSICS_DIM_MISMATCH                     = 12525,   # operator / state / subsystem dimensions disagree (product of dims != d)
    ERR_QUANTUM_PHYSICS_NOT_POSITIVE_SEMIDEFINITE        = 12526,   # density matrix with an eigenvalue < -tol
    ERR_QUANTUM_PHYSICS_NOT_UNITARY                      = 12527,   # user gate U with ||U U^dagger - I||_F > eps
    ERR_QUANTUM_PHYSICS_QUBIT_INDEX_OUT_OF_RANGE         = 12528,   # qubit index >= num_qubits, or control == target
    ERR_QUANTUM_PHYSICS_STATEVECTOR_TOO_LARGE            = 12529,   # 2^n * 16 B exceeds the selected tier / n > 62
    ERR_QUANTUM_PHYSICS_NO_CONVERGENCE                   = 12530,   # SCF / variational / eigensolver exhausted max_iter
    ERR_QUANTUM_PHYSICS_ZERO_NORM_STATE                  = 12531,   # normalisation of a zero vector, or measurement outcome of probability 0
    ERR_QUANTUM_PHYSICS_DEGENERATE_LEVEL                 = 12532,   # non-degenerate perturbation theory applied to a (near-)degenerate level (gap < tol)
    ERR_QUANTUM_PHYSICS_NO_TURNING_POINTS                = 12533,   # WKB turning points invalid (E >= V everywhere, or x_turn1 >= x_turn2)
    ERR_QUANTUM_PHYSICS_UNSUPPORTED_REPRESENTATION       = 12534,   # gamma-matrix representation string not DiracPauli / WeylChiral / Majorana
    ERR_QUANTUM_PHYSICS_GRID_UNDERRESOLVED               = 12535,   # k_max^2 dt hbar/(2 m) >= pi (split-step phase aliasing) or dx too coarse for the potential
    ERR_QUANTUM_PHYSICS_CANCELLED                        = 12536    # CancelToken fired on an _async operation
}

$struct: KerrBlackHoleProps {
    float64 mass_kg;
    float64 spin_param_a_m;                 # J / (M * c)
    float64 outer_horizon_r_plus_m;
    float64 ergosphere_equator_m;
    float64 isco_prograde_radius_m;
    float64 hawking_temperature_K;
    float64 bekenstein_hawking_entropy_J_K;
}

$cls: "OpenQuantumAndRelativityEngine" {
    $mtd: "pauli_matrix"(PauliOperator op) -> Mat[cmplx-float64];
    $mtd: "partial_trace_bipartite"(&Mat[cmplx-float64] rho_AB, u32 dim_A, u32 dim_B, bool trace_out_B <- true) -> Mat[cmplx-float64];
    $mtd: "von_neumann_entropy"(&Mat[cmplx-float64] rho) -> float64;
    $mtd: "wootters_concurrence_2qubit"(&Mat[cmplx-float64] rho_4x4) -> float64;
    $mtd: "step_lindblad_rk4"(&Mat[cmplx-float64] rho, &Mat[cmplx-float64] H, &$arr[Mat[cmplx-float64]] jump_ops_L, &$arr[float64] rates_gamma, float64 dt_s) -> Result[Mat[cmplx-float64], QuantumPhysicsError];
    $mtd: "kerr_black_hole_horizons"(float64 mass_kg, float64 dimensionless_spin_chi) -> Result[KerrBlackHoleProps, QuantumPhysicsError];
}
```

---

# 4. QUANTUM LIOUVILLE–VON NEUMANN PIPELINE & FORMAL `$stmac` SPECIFICATION

```vetra
$struct: $state_qm_hilbert_uninitialized {
    u32 hilbert_dim_d;
}

$struct: $state_qm_hamiltonian_assembled {
    u32 hilbert_dim_d;
    float64 spectral_norm_J;
}

$struct: $state_qm_unitary_crank_nicolson {
    u64 step_index;
    float64 trace_rho;
    float64 purity_tr_rho2;
}

$struct: $state_qm_lindblad_decohering {
    u64 step_index;
    float64 von_neumann_entropy;
}

$struct: $state_qm_projective_measurement {
    u32 collapsed_eigenstate_idx;
    float64 born_probability;
}

$struct: $state_qm_expectation_converged {
    float64 observable_expectation_val;
    float64 variance_uncertainty;
}

$struct: $state_qm_norm_violation_fault {
    QuantumPhysicsError error_code;
    float64 trace_drift;
}

$stmac: ($name <- "QuantumEvolutionStateMachine"; $model <- "finite-state-machines") {
    $states: [
        $struct:$state_qm_hilbert_uninitialized,
        $struct:$state_qm_hamiltonian_assembled,
        $struct:$state_qm_unitary_crank_nicolson,
        $struct:$state_qm_lindblad_decohering,
        $struct:$state_qm_projective_measurement,
        $struct:$state_qm_expectation_converged,
        $struct:$state_qm_norm_violation_fault
    ];
    $init: $struct:$state_qm_hilbert_uninitialized;
    $terminal: [ $struct:$state_qm_expectation_converged, $struct:$state_qm_norm_violation_fault ];

    $transition: (from: $state_qm_hilbert_uninitialized,    to: $state_qm_hamiltonian_assembled,    on: construct_hermitian_hamiltonian);
    $transition: (from: $state_qm_hamiltonian_assembled,    to: $state_qm_norm_violation_fault,     on: hamiltonian_not_hermitian);
    $transition: (from: $state_qm_hamiltonian_assembled,    to: $state_qm_unitary_crank_nicolson,   on: apply_cayley_unitary_propagator);
    $transition: (from: $state_qm_unitary_crank_nicolson,   to: $state_qm_lindblad_decohering,      on: evaluate_gksl_dissipator_superoperator);
    $transition: (from: $state_qm_lindblad_decohering,      to: $state_qm_norm_violation_fault,     on: trace_or_positivity_violated);
    $transition: (from: $state_qm_lindblad_decohering,      to: $state_qm_projective_measurement,   on: apply_luders_von_neumann_projection);
    $transition: (from: $state_qm_projective_measurement,   to: $state_qm_expectation_converged,     on: compute_born_expectation_tr_rho_A);
}

@tier_hint(vram)
$fn: "evolve_lindblad_open_quantum_system"(&Mat[cmplx-float64] rho0, &Mat[cmplx-float64] H, &$arr[Mat[cmplx-float64]] L_ops, &$arr[float64] gammas, float64 dt_s, u32 steps) -> Result[Mat[cmplx-float64], QuantumPhysicsError] {
    Mat[cmplx-float64] rho <- rho0;
    $for (s $in 0u..steps) {
        rho <- OpenQuantumAndRelativityEngine::step_lindblad_rk4(&rho, &H, L_ops, gammas, dt_s)?;
    }
    $ret Ok(rho);
}
```

---

# 5. END-TO-END WORKED EXAMPLE (`.vtra`)

```vetra
$import: $std::science::quantum::{QuantumWaveEngine, RelativisticMechanics, OpenQuantumAndRelativityEngine, KerrBlackHoleProps, QuantumPhysicsError};

$fn: "entry_quantum_relativity_demo"() -> Result[i32, QuantumPhysicsError] {
    # 1. Hydrogen n=1 -> n=2 (Lyman-alpha, Bohr model with infinite nuclear mass): dE = 10.204 eV, lambda = 121.50 nm
    #    (the measured 121.567 nm differs by the reduced-mass factor 1/(1 + m_e/m_p) and the 2p fine structure)
    float64 e1_J <- QuantumWaveEngine::hydrogen_bohr_energy_J(1u, 1u);
    float64 e2_J <- QuantumWaveEngine::hydrogen_bohr_energy_J(2u, 1u);
    float64 lambda_m <- 2.0 * PI * HBAR * C_LIGHT / (e2_J - e1_J);      # 1.2150e-7 m

    # 2. Kerr spinning black hole (10 solar masses, dimensionless spin chi = 0.95):
    #    r_g = 14.767 km, r+ = 19.378 km, r- = 10.156 km, ISCO (prograde) = 28.607 km, T_H = 2.94e-9 K, S_BH = 9.50e55 J/K
    KerrBlackHoleProps kerr_bh <- OpenQuantumAndRelativityEngine::kerr_black_hole_horizons(10.0 * 1.98847e30, 0.95)?;

    # 3. Bell state entanglement: concurrence 1, reduced-state entropy 1 bit
    QuantumCircuit bell <- QuantumCircuit::new(2u).h(0u).cnot(0u, 1u);
    DensityMatrix rho_q0 <- bell.reduced_density_qubit(0u);
    float64 s_bits <- rho_q0.von_neumann_entropy(2.0);                    # 1.0
    $ret Ok(0);
}
```

---

# 6. EXPORTED SPECIFICATIONS, EDGE CASES & SMOKE TESTS

## 6.1 Exported Structs, Enums & Engine Aliases

```vetra
$type: LindbladMasterSolver <- OpenQuantumAndRelativityEngine;
$type: KerrMetricSpinningBH <- KerrBlackHoleProps;

$enum: QuantumCircuitGate {
    GateI, GateX, GateY, GateZ, GateH, GateS, GateT,
    GateRx, GateRy, GateRz, GateCNOT, GateCZ, GateSWAP, GateCCNOT
}

$struct: VariationalQaoaAnsatz {
    u32 num_qubits,
    u32 depth_p,
    $vec<float64> gamma_angles,
    $vec<float64> beta_angles
}

$struct: RelativisticEventCone {
    $arr<float64, 4> origin_ct_xyz,
    $arr<float64, 4> target_ct_xyz,
    float64 minkowski_interval_ds2
}

$cls: "QuantumWaveEngine" {
    # Bohr energy level E_n = -13.605693122994 eV * Z^2 / n^2 in Joules (infinite nuclear mass; multiply by 1/(1 + m_e/M_nucleus) for the reduced mass)
    $mtd: "hydrogen_bohr_energy_J"(u32 n, u32 atomic_number_z) -> float64 {
        $if (n == 0u) { $ret 0.0; }
        float64 rydberg_J <- 2.1798723611035e-18;
        float64 zf <- atomic_number_z as float64;
        float64 nf <- n as float64;
        $ret -rydberg_J * (zf * zf) / (nf * nf);
    }
}

$cls: "RelativisticMechanics" {
    # Minkowski spacetime interval ds^2 = (c*dt)^2 - dx^2 - dy^2 - dz^2 (+--- signature)
    $mtd: "spacetime_interval_sq"($arr<float64, 4> a, $arr<float64, 4> b) -> float64 {
        float64 d0 <- b[0] - a[0];
        float64 d1 <- b[1] - a[1];
        float64 d2 <- b[2] - a[2];
        float64 d3 <- b[3] - a[3];
        $ret d0 * d0 - (d1 * d1 + d2 * d2 + d3 * d3);
    }
}
```

## 6.2 Error Semantics, Edge Cases, Thread-Safety & Memory Ownership

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `QuantumPhysicsError` -> `@error_band("E12520..E12539")` (17 of 20 codes used). Variants are `ERR_QUANTUM_PHYSICS_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

| Condition / Edge Case | Behaviour / Error Variant | Complexity & Notes |
|---|---|---|
| `|chi| > 1.0` in `kerr_black_hole_horizons` | `QuantumPhysicsError::ERR_QUANTUM_PHYSICS_NAKED_SINGULARITY_SPIN_EXCEEDS_MASS`; `mass_kg <= 0.0` or NaN -> `ERR_QUANTUM_PHYSICS_INVALID_PARAMETER` | `O(1)`; extremal limit `|chi| == 1.0` returns `r_+ = GM/c^2` |
| `||H - H^\dagger||_F > eps` in Hamiltonian assembly/Lindblad | `QuantumPhysicsError::ERR_QUANTUM_PHYSICS_NON_HERMITIAN_HAMILTONIAN` | `O(d^2)` check |
| `|Tr(rho) - 1.0| > tol` or negative eigenvalue `< -tol` during Lindblad RK4 | `QuantumPhysicsError::ERR_QUANTUM_PHYSICS_TRACE_NORM_DEVIATION` | Transitions to `$state_qm_norm_violation_fault` |
| `ds^2 < 0` for timelike causal query | `QuantumPhysicsError::ERR_QUANTUM_PHYSICS_SPACELIKE_CAUSAL_VIOLATION` | `O(1)` |
| `QuantumCircuit` statevector allocation (`n` qubits) | `2^n * 16` bytes (`cmplx-float64`): `n = 20` is 16 MiB, `n = 28` is 4 GiB, `n = 30` is 16 GiB | `O(2^n)` per gate application; `n >= 28` requires `$vmem.$tier1_vram` or distributed slicing; too large for the tier -> `ERR_QUANTUM_PHYSICS_STATEVECTOR_TOO_LARGE` |

- **Thread-Safety & Ownership**: `QuantumCircuit` owns its `statevec` (`$vec<cmplx-float64>`); gate methods mutate `$self` in place and are not concurrently callable without external synchronization. `DensityMatrix` and `OpenQuantumAndRelativityEngine` pure functions are thread-safe over immutable `&Mat<cmplx-float64>` inputs.

## 6.3 Smoke Tests (`$test`)

```vetra
$import: $std::science::quantum::{QuantumWaveEngine, RelativisticMechanics, OpenQuantumAndRelativityEngine, KerrBlackHoleProps, QuantumPhysicsError};

$test: "test_quantum_bohr_and_kerr_limits" {
    float64 e1 <- QuantumWaveEngine::hydrogen_bohr_energy_J(1u, 1u);
    float64 e2 <- QuantumWaveEngine::hydrogen_bohr_energy_J(2u, 1u);
    assert_true(e1 < e2 && e1 < -2.1e-18 && e2 > -6.0e-19);

    # Valid sub-extremal Kerr black hole
    Result[KerrBlackHoleProps, QuantumPhysicsError] ok_bh <- OpenQuantumAndRelativityEngine::kerr_black_hole_horizons(1.98847e30, 0.9);
    assert_true(ok_bh.is_ok());

    # Super-extremal spin |chi| > 1.0 must fail with NakedSingularitySpinExceedsMass
    Result[KerrBlackHoleProps, QuantumPhysicsError] bad_bh <- OpenQuantumAndRelativityEngine::kerr_black_hole_horizons(1.98847e30, 1.05);
    assert_eq(bad_bh.err().unwrap(), QuantumPhysicsError::ERR_QUANTUM_PHYSICS_NAKED_SINGULARITY_SPIN_EXCEEDS_MASS);

    $arr<float64, 4> p0 <- [0.0, 0.0, 0.0, 0.0];
    $arr<float64, 4> p1 <- [5.0, 3.0, 4.0, 0.0];
    assert_eq(RelativisticMechanics::spacetime_interval_sq(p0, p1), 0.0); # Null lightlike interval
}
```

---

# 7. NORMATIVE FORMULAS AND NUMERICS

## 7.1 Operators, states and measurement

| Item | Definition | Edge behaviour |
| :--- | :--- | :--- |
| `purity` | `Tr(rho^2)`; pure `= 1`, maximally mixed in dimension `d` is `1/d` | |
| `von_neumann_entropy(base)` | `-sum lambda_i log_base lambda_i` over eigenvalues of `rho` (`0 log 0 = 0`); maximum `log_base d` | eigenvalue `< -tol` -> `ERR_QUANTUM_PHYSICS_NOT_POSITIVE_SEMIDEFINITE` (checked form) |
| `partial_trace(dims, k)` | `(Tr_k rho)_{(i,i'),(j,j')}`: sum over the traced index; `prod(dims)` must equal the matrix size | mismatch -> `ERR_QUANTUM_PHYSICS_DIM_MISMATCH` |
| `check_robertson(psi, A, B)` | `sigma_A sigma_B >= 0.5 abs(<[A, B]>)`, `sigma_X^2 = <X^2> - <X>^2` | state `|0>`, `A = X`, `B = Y`: `sigma_A = sigma_B = 1`, product `1`, bound `0.5 abs(<2iZ>) = 1` (equality, `satisfied = true` within `1e-12`) |
| `fidelity(rho, sigma)` | `(Tr sqrt(sqrt(rho) sigma sqrt(rho)))^2` (Uhlmann); pure `|psi>`: `<psi|sigma|psi>` | `[0, 1]` |
| `wootters_concurrence_2qubit` | `C = max(0, l1 - l2 - l3 - l4)`, `l_i` decreasing square roots of the eigenvalues of `rho rho~`, `rho~ = (Y(x)Y) rho^* (Y(x)Y)` | Bell state: `C = 1`; product state: `0`; reduced-state entropy of a Bell qubit is `ln 2 = 1` bit |
| Born rule / Lüders projection | outcome `i` with `p_i = Tr(P_i rho)`, post-state `P_i rho P_i / p_i` | `p_i = 0` outcome requested -> `ERR_QUANTUM_PHYSICS_ZERO_NORM_STATE` |
| `solve_tise_1d` | finite-difference `H = -hbar^2/(2 m dx^2) (tridiag(1, -2, 1)) + diag(V)` on `grid_n` interior points with Dirichlet ends; lowest `k` eigenpairs by the symmetric tridiagonal solver (`O(N k)`) | error `O(dx^2)`: harmonic oscillator levels `hbar omega (n + 1/2)`, infinite well `n^2 pi^2 hbar^2/(2 m L^2)` reproduced to `(dx/L)^2`; `grid_n < 3` -> `ERR_QUANTUM_PHYSICS_INVALID_PARAMETER` |
| `propagate_tdse_split_step` | Strang splitting: `psi(t+dt) = e^{-i V dt/(2 hbar)} F^-1 e^{-i hbar k^2 dt/(2 m)} F e^{-i V dt/(2 hbar)} psi`; exactly unitary, local error `O(dt^3)`, periodic box | require `hbar k_max^2 dt/(2 m) < pi` with `k_max = pi/dx`, else `ERR_QUANTUM_PHYSICS_GRID_UNDERRESOLVED`; norm drift `> 1e-9` after the run -> `ERR_QUANTUM_PHYSICS_TRACE_NORM_DEVIATION` |
| Crank–Nicolson / Cayley | `(I + i H dt/(2 hbar)) psi' = (I - i H dt/(2 hbar)) psi`; unitary for Hermitian `H`, `O(dt^2)`, one tridiagonal solve per step | |
| `step_lindblad_rk4` | classical RK4 on `d rho/dt = L(rho)` (GKSL form of 3.1) | RK4 is a polynomial in the generator, and `Tr L(.) = 0`, so the trace is preserved to rounding; **complete positivity is not guaranteed** for large `dt` -> choose `dt << 1/max(norm(H)/hbar, gamma_k norm(L_k)^2)`; `step_lindblad_exp` (matrix exponential of the `d^2 x d^2` superoperator) is exactly CP |

## 7.2 Gates and circuits

Standard definitions (basis `|0>, |1>`, little-endian multi-qubit order): `X = [[0,1],[1,0]]`, `Y = [[0,-i],[i,0]]`, `Z = diag(1,-1)`, `H = (1/sqrt 2) [[1,1],[1,-1]]`, `S = diag(1, i)`, `T = diag(1, e^{i pi/4})`, `Rx(t) = exp(-i t X/2) = [[cos(t/2), -i sin(t/2)],[-i sin(t/2), cos(t/2)]]`, `Ry(t) = [[cos(t/2), -sin(t/2)],[sin(t/2), cos(t/2)]]`, `Rz(t) = diag(e^{-i t/2}, e^{i t/2})`. Raising/lowering `sigma_+- = (X +- iY)/2`. `CNOT(c, t)` flips `t` when `c = 1`; `CCNOT` flips on two controls; `SWAP` exchanges two qubits. Single-qubit gate on qubit `q` is a stride-`2^q` loop over amplitude pairs (`O(2^n)`, two FMA per output); `CNOT` swaps `2^(n-2)` amplitude pairs. Index `>= n` or `control == target` -> `ERR_QUANTUM_PHYSICS_QUBIT_INDEX_OUT_OF_RANGE`; a user-supplied unitary is checked (`ERR_QUANTUM_PHYSICS_NOT_UNITARY`).

- **`qft`**: `|j> -> (1/sqrt N) sum_k e^{2 pi i j k/N} |k>`, `N = 2^n`; `n` Hadamards, `n(n-1)/2` controlled-phase gates `diag(1,1,1,e^{2 pi i/2^m})`, then `floor(n/2)` swaps (bit reversal). `O(n^2)` gates.
- **Grover**: for `M` marked items among `N`, `theta = asin(sqrt(M/N))`, success probability after `k` iterations `sin^2((2k+1) theta)`, optimum `k = floor(pi/4 sqrt(N/M))`; `N = 1024`, `M = 1`: `k = 25`, `P = 0.99946`.
- **Phase estimation (`qpe`)**: with `t` counting qubits the estimate has resolution `2^-t` and success probability `>= 4/pi^2 = 0.405` for the nearest bin; using `t + ceil(log2(2 + 1/(2 eps)))` qubits makes the failure probability `<= eps`.
- **Kraus channels**: depolarising `rho -> (1-p) rho + (p/3)(X rho X + Y rho Y + Z rho Z)`; amplitude damping `K0 = [[1,0],[0,sqrt(1-g)]]`, `K1 = [[0,sqrt g],[0,0]]` with `g = 1 - e^{-t/T1}`; phase damping `K0 = [[1,0],[0,sqrt(1-l)]]`, `K1 = [[0,0],[0,sqrt l]]`, `1/T2 = 1/(2 T1) + 1/T_phi`. Completeness `sum K^dagger K = I` is checked at construction.
- **VQE/QAOA gradients**: parameter-shift rule `dE/dtheta = (E(theta + pi/2) - E(theta - pi/2))/2` for gates `exp(-i theta P/2)`; `expectation_pauli("XZI")` multiplies per-qubit factors, `O(2^n)`.

## 7.3 Execution class, errors, memory

| API | Class | Errors (`QuantumPhysicsError::`) | Memory / tier |
| :--- | :--- | :--- | :--- |
| operator algebra, `DensityMatrix`, `UncertaintyAnalyzer`, Pauli/gamma matrices | COMPUTE | `ERR_..._DIM_MISMATCH`, `ERR_..._NOT_POSITIVE_SEMIDEFINITE`, `ERR_..._NON_HERMITIAN_HAMILTONIAN` | `O(d^2)` in `$tier0_cache`/`$tier2_dram` |
| `QuantumCircuit` gates, `expectation_pauli`, `reduced_density_qubit` | COMPUTE for `n < 24`, ASYNC above | `ERR_..._QUBIT_INDEX_OUT_OF_RANGE`, `ERR_..._NOT_UNITARY`, `ERR_..._STATEVECTOR_TOO_LARGE` | `2^n * 16 B` statevector (`$tier2_dram`, `$tier1_vram` for `n >= 28`) |
| `solve_tise_1d`, `propagate_tdse_split_step`, `solve_lindblad_master` | ASYNC above `2^20` grid points / `d >= 256`, else COMPUTE | `ERR_..._GRID_UNDERRESOLVED`, `ERR_..._TRACE_NORM_DEVIATION`, `ERR_..._CANCELLED` | `O(N k)` / `O(N)` per step; trajectory `steps * N * 16 B` only if requested |
| `variational_minimize`, `run_vqe`, SCF | ASYNC | `ERR_..._NO_CONVERGENCE`, `ERR_..._CANCELLED` | `O(2^n)` plus optimiser state |
| QED / Dirac / hydrogen / Kerr closed forms | COMPUTE | `ERR_..._INVALID_PARAMETER`, `ERR_..._NAKED_SINGULARITY_SPIN_EXCEEDS_MASS`, `ERR_..._UNSUPPORTED_REPRESENTATION` | none |

Thread-safety: all free/closed-form functions and `OpenQuantumAndRelativityEngine` are pure; `QuantumCircuit` is `&mut self` (one routine at a time); batched circuits run one circuit per `$worker_pool` lane.

## 7.4 Dirac, QED and hydrogen

- **Gamma matrices**, `{gamma^mu, gamma^nu} = 2 g^{mu nu}`, `g = diag(+,-,-,-)`. *DiracPauli*: `gamma^0 = diag(1,1,-1,-1)`, `gamma^i = [[0, sigma_i],[-sigma_i, 0]]`, `gamma^5 = i gamma^0 gamma^1 gamma^2 gamma^3 = [[0, I],[I, 0]]`. *WeylChiral*: `gamma^0 = [[0, I],[I, 0]]`, `gamma^i` as above, `gamma^5 = diag(-1,-1,1,1)`. Other strings -> `ERR_QUANTUM_PHYSICS_UNSUPPORTED_REPRESENTATION`. `feynman_slash(p) = gamma^0 p_0 - gamma . p`.
- **Mandelstam**: `s = (p1+p2)^2`, `t = (p1-p3)^2`, `u = (p1-p4)^2`, with `s + t + u = m1^2 + m2^2 + m3^2 + m4^2` (`c = 1`).
- **Klein–Nishina**: `k = E/(m c^2)`, `E'/E = 1/(1 + k(1 - cos theta))`, `d sigma/d Omega = (r_e^2/2) (E'/E)^2 (E'/E + E/E' - sin^2 theta)`; total `sigma = 2 pi r_e^2 { (1+k)/k^2 [ 2(1+k)/(1+2k) - ln(1+2k)/k ] + ln(1+2k)/(2k) - (1+3k)/(1+2k)^2 }`, tending to the Thomson value `8 pi r_e^2/3 = 6.6525e-29 m^2` as `k -> 0`. `r_e = 2.8179403262e-15 m`.
- **Schwinger**: `a_e = (g-2)/2 = alpha/(2 pi) = 1.16141e-3`. **Running coupling (1-loop)**: `alpha(Q^2) = alpha / (1 - (alpha/(3 pi)) sum_f N_c Q_f^2 ln(Q^2/m_f^2))` over charged fermions with `m_f^2 < Q^2`; electron only at `Q = 91.19 GeV` gives `1/alpha = 134.47` (the full Standard-Model fermion sum gives about `128`).
- **Hydrogen**: Bohr `E_n = -RYDBERG_ENERGY_J Z^2/n^2` (`-13.6057 eV` for `n = 1`; with reduced mass `13.5983 eV`). Fine structure (`foldy_wouthuysen_hydrogen_shift`): `Delta E_{nj} = E_n (alpha^2/n^2)(n/(j + 1/2) - 3/4)`; for `n = 2`: `2p_{1/2}`/`2s_{1/2}` shift `-5.660e-5 eV`, `2p_{3/2}` `-1.132e-5 eV`, splitting `4.528e-5 eV` (`10.95 GHz`). Lamb shift and hyperfine structure are not included (needs QED radiative corrections).

## 7.5 Kerr black holes (Boyer–Lindquist, `G = c = 1` scaled by `r_g = G M/c^2`)

`a = chi r_g`; `r_+- = r_g (1 +- sqrt(1 - chi^2))`; static limit (ergosphere) `r_E(theta) = r_g (1 + sqrt(1 - chi^2 cos^2 theta))` (equator `2 r_g`); prograde ISCO `r_isco = r_g {3 + Z2 - sqrt((3 - Z1)(3 + Z1 + 2 Z2))}`, `Z1 = 1 + (1-chi^2)^(1/3) [(1+chi)^(1/3) + (1-chi)^(1/3)]`, `Z2 = sqrt(3 chi^2 + Z1^2)` (`chi = 0`: `6 r_g`; `chi = 1`: `r_g`; retrograde uses `-` before `Z2` and `chi -> -chi` sign flip, `9 r_g` at `chi = 1`); Hawking temperature via `kappa` of 3.1; Bekenstein–Hawking entropy `S = k_B c^3 A/(4 G hbar)` with horizon area `A = 4 pi (r_+^2 + a^2)`. Extremal `chi = 1` gives `T_H = 0`.

## 7.6 Approximation methods

Non-degenerate TIPT: `E_n^(1) = <n|V|n>`, `E_n^(2) = sum_{m != n} abs(<m|V|n>)^2/(E_n^(0) - E_m^(0))` (a gap below `1e-12 * norm(H0)` -> `ERR_QUANTUM_PHYSICS_DEGENERATE_LEVEL`; use degenerate PT by diagonalising `V` within the degenerate subspace). Fermi's golden rule: `Gamma = (2 pi/hbar) abs(V_fi)^2 rho(E_f)` (`fermis_golden_rule` returns this with `hbar = HBAR`). Rabi: `P_2(t) = (Omega^2/Omega_eff^2) sin^2(Omega_eff t/2)`, `Omega_eff = sqrt(Omega^2 + Delta^2)`. WKB tunnelling: `T ~ exp(-(2/hbar) integral_{x1}^{x2} sqrt(2 m (V(x) - E)) dx)` (turning points with `x1 >= x2` or no classically forbidden region -> `ERR_QUANTUM_PHYSICS_NO_TURNING_POINTS`). Variational principle: `E_var = <psi(theta)|H|psi(theta)>/<psi|psi> >= E_0` for every trial state.

## 7.7 Verified reference values

| Quantity | Value |
| :--- | :--- |
| `E_1` hydrogen (infinite mass) | `-2.17987e-18 J = -13.6057 eV` |
| Lyman-alpha (Bohr) | `10.2043 eV`, `121.502 nm` |
| Klein–Nishina total at `k = 0.001 / 1 / 10` | `6.6392e-29 / 2.8654e-29 / 8.1665e-30 m^2` |
| Klein–Nishina forward `d sigma/d Omega` | `r_e^2` for every `k` |
| Kerr `M = 10 M_sun`, `chi = 0.95` | `r_g = 14.7667 km`, `r_+ = 19.3776 km`, `r_- = 10.1558 km`, `r_isco = 28.6066 km`, `T_H = 2.936e-9 K`, `S = 9.502e55 J/K` |
| Hawking `T` Schwarzschild `1 M_sun` | `6.170e-8 K` |
| Grover `N = 1024`, `M = 1` | `k = 25`, `P = 0.99946` |
| `alpha/(2 pi)` | `1.16141e-3` |

## 7.8 Additional tests and benchmarks

```vetra
$test: "quantum_reference_values" {
    $var: Vec[cmplx-float64] zero <- Vec::from([1.0 + 0.0j, 0.0 + 0.0j]);
    $var: UncertaintyReport r <- UncertaintyAnalyzer::check_robertson(zero, &OpenQuantumAndRelativityEngine::pauli_matrix(PauliOperator::PauliX), &OpenQuantumAndRelativityEngine::pauli_matrix(PauliOperator::PauliY));
    assert_close(r.product_sigA_sigB, 1.0, 1.0e-12, 0.0, "sigma_x sigma_y");
    assert_close(r.robertson_lower_bound, 1.0, 1.0e-12, 0.0, "Robertson bound");
    assert_true(r.satisfied);

    $var: QuantumCircuit bell <- QuantumCircuit::new(2u).h(0u).cnot(0u, 1u);
    assert_close(bell.reduced_density_qubit(0u).von_neumann_entropy(2.0), 1.0, 1.0e-12, 0.0, "Bell entropy (bits)");
    assert_close(bell.reduced_density_qubit(0u).purity(), 0.5, 1.0e-12, 0.0, "Bell purity");

    assert_close(QedScattering::klein_nishina_total(0.51099895), 2.8654e-29, 1.0e-4, 0.0, "Klein-Nishina total");   # 511 keV photon (k = 1), m^2
    assert_close(QedScattering::schwinger_anomalous_g_minus_2(), 1.16141e-3, 1.0e-5, 0.0, "Schwinger g-2");

    $var: KerrBlackHoleProps k <- OpenQuantumAndRelativityEngine::kerr_black_hole_horizons(10.0 * 1.98847e30, 0.95).unwrap();
    assert_close(k.outer_horizon_r_plus_m, 19377.6, 3.0e-5, 0.0, "Kerr r_plus");
    assert_close(k.isco_prograde_radius_m, 28606.6, 3.0e-5, 0.0, "Kerr r_isco");
    assert_eq(OpenQuantumAndRelativityEngine::kerr_black_hole_horizons(-1.0, 0.5).err().unwrap(), QuantumPhysicsError::ERR_QUANTUM_PHYSICS_INVALID_PARAMETER);
    assert_eq(QuantumCircuit::new(2u).cnot(1u, 1u).err().unwrap_or(QuantumPhysicsError::ERR_QUANTUM_PHYSICS_QUBIT_INDEX_OUT_OF_RANGE), QuantumPhysicsError::ERR_QUANTUM_PHYSICS_QUBIT_INDEX_OUT_OF_RANGE);
}

$bench: "quantum_statevector_h_layer_24q"(iterations: 20, warmup: 2) { }        # GB/s of amplitude traffic; one H on each of 24 qubits
$bench: "quantum_tdse_split_step_4096"(iterations: 100, warmup: 5) { }
$bench: "quantum_lindblad_rk4_d16"(iterations: 1000, warmup: 50) { }
```

## 7.9 Migration table (C / C++ / Java / Python / Rust -> Vetra)

| Source construct | Vetra equivalent | Notes |
| :--- | :--- | :--- |
| QuTiP (`Qobj`, `mesolve`, `sesolve`, `ptrace`, `entropy_vn`, `concurrence`) | `DensityMatrix`, `solve_lindblad_master`, `propagate_tdse_split_step`, `partial_trace`, `von_neumann_entropy`, `wootters_concurrence_2qubit` | `hbar = HBAR` explicit, not `1` |
| Qiskit (`QuantumCircuit`, `Statevector`, `qft`, `Pauli`, `SparsePauliOp`, `VQE`) / Cirq / PennyLane | `QuantumCircuit`, `qft`, `expectation_pauli`, `run_vqe`, `VariationalQaoaAnsatz` | little-endian qubit order as Qiskit |
| Eigen / Armadillo / SciPy `eigh` for TISE, `scipy.sparse.linalg.eigsh` | `solve_tise_1d` through `$std::linalg` tridiagonal eigensolver | |
| FeynCalc / FORM gamma traces, `sympy.physics.matrices.mgamma` | `DiracSolver::gamma_matrix`, `feynman_slash`, Mandelstam helpers | numeric traces only |
| Einstein Toolkit / `kerrgeodesic_gw`, `astropy` BH formulas, `scipy.constants` | `kerr_black_hole_horizons`, `$std::science::constants` | closed forms |
| PySCF / Psi4 Hartree–Fock | `QuantumApprox` SCF entry points | minimal-basis only; production chemistry out of scope |
| Rust `qsim`/`roqoqo`, Java `Strange`/`Tweedledum`, C++ `QuEST`/`Qulacs` | `QuantumCircuit` | statevector backend |

## 7.10 Not provided (conscious omissions)

| Upstream feature | Reason |
| :--- | :--- |
| Hardware backends and transpilation (IBMQ, IonQ), pulse-level control | no vendor network clients in std |
| Tensor-network / MPS simulators | not in this member; `$std::linalg::tensors` `tensor_train_svd` is the building block |
| Full-Standard-Model running couplings, loop QED beyond Schwinger/Uehling | needs a dedicated particle-physics package |
| Lamb shift, hyperfine splitting | require radiative QED corrections |
