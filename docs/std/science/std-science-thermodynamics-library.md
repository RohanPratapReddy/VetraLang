# SCIENCE PACKAGE MEMBER: THERMODYNAMICS, GIBBS FREE ENERGY, HEAT & STATMECH ($std::science::thermodynamics, statmech)

- **NOTE**: Member #4 of the **`std-science`** Standard Library Package ([`std-science-library.md`](std-science-library.md), `$default` scope). Defines `$std::science::thermodynamics` and `$std::science::statmech`.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.

---

# 1. EQUATIONS OF STATE, HEAT, GIBBS/HELMHOLTZ POTENTIALS & CYCLES (`$std::science::thermodynamics`)

| Thermodynamic Feature | Governing Equations & Physical Models | Key Functions / Methods |
| :--- | :--- | :--- |
| **Equations of State (`EOS`)** | Ideal Gas ($PV=nRT$), **Van der Waals**, **Redlich–Kwong**, **Peng–Robinson**, Virial + Critical Compressibility $Z_c$ | `solve_eos_pressure`, `solve_eos_molar_volume` |
| **First Law & Thermodynamic Potentials** | Heat $Q$, Work $W=\int PdV$, **Internal Energy $U$**, **Enthalpy $H=U+PV$**, **Helmholtz Free Energy $F=U-TS$**, **Gibbs Free Energy $G=H-TS$**, **Maxwell Relations**, **Gibbs–Helmholtz**, Chemical Potential $\mu_i$, Equilibrium $K_{eq}=e^{-\Delta G^\circ/RT}$ | `GibbsHelmholtz::delta_g`, `chemical_potential`, `equilibrium_constant_keq`, `clausius_clapeyron_vapor_p` |
| **Processes & Heat Engine Cycles** | `Isothermal`, `Isobaric`, `Isochoric`, `Adiabatic` ($PV^\gamma=\text{const}$), `Polytropic`, `Carnot`, `Otto`, `Diesel`, `Brayton`, `Rankine`, Refrigeration `COP` | `process_step`, `cycle_efficiency` |
| **Heat Transfer & Radiation** | **Fourier Conduction** ($\mathbf{q}=-k\nabla T$), **Convection** ($h(T_s-T_\infty)$), **Planck Blackbody** $B_\lambda(T)$, **Stefan–Boltzmann** ($\sigma T^4$), **Wien** ($\lambda_{\max}T=b$) | `solve_heat_conduction_pde`, `planck_spectral_radiance`, `stefan_boltzmann_flux` |

# 2. STATISTICAL MECHANICS & PARTITION FUNCTIONS (`$std::science::statmech`)

- **Microcanonical / Canonical / Grand Canonical**: Discrete & continuous partition functions $Z = \sum g_i e^{-E_i/k_B T}$, Free Energy $F = -k_B T \ln Z$, Entropy $S = -k_B \sum p_i \ln p_i$, **Maxwell–Boltzmann** speed distribution, **Fermi–Dirac** & **Bose–Einstein** quantum occupation statistics, and **Debye** phonon heat capacity.

```vetra
$enum: EosKind          { IdealGas, VanDerWaals, RedlichKwong, PengRobinson }
$enum: ThermoProcess    { Isothermal, Isobaric, Isochoric, AdiabaticReversible, Polytropic, IsenthalpicJouleThomson }

$struct: ThermoState {
    float64 pressure_Pa;
    float64 volume_m3;
    float64 temp_K;
    float64 moles_n;
    float64 internal_energy_U_J;
    float64 enthalpy_H_J;
    float64 entropy_S_J_K;
    float64 helmholtz_F_J;
    float64 gibbs_G_J;
}

$cls: "EquationOfState" {
    $mtd: "peng_robinson_pressure"(float64 T_K, float64 v_molar, float64 Tc, float64 Pc, float64 acentric_w) -> float64;
    $mtd: "van_der_waals_pressure"(float64 T_K, float64 v_molar, float64 a, float64 b) -> float64;
    $mtd: "process_work_and_heat"(ThermoState s1, ThermoProcess proc, float64 target_V_or_P, float64 gamma_cp_cv <- 1.4, float64 poly_n <- 1.2) -> (ThermoState s2, float64 Q_heat_J, float64 W_work_J, float64 dS_J_K);
    $mtd: "carnot_efficiency"(float64 T_cold_K, float64 T_hot_K) -> float64;
}

$cls: "GibbsHelmholtz" {
    $mtd: "delta_g"(float64 delta_h_J, float64 temp_K, float64 delta_s_J_K) -> float64; # dG = dH - T dS
    $mtd: "helmholtz_f"(float64 U_J, float64 temp_K, float64 S_J_K) -> float64;         # F = U - T S
    $mtd: "equilibrium_constant_keq"(float64 delta_g_std_J, float64 temp_K) -> float64;
    $mtd: "clausius_clapeyron_p2"(float64 p1_Pa, float64 T1_K, float64 T2_K, float64 dH_vap_J_mol) -> float64;
    $mtd: "planck_spectral_radiance"(float64 wavelength_m, float64 temp_K) -> float64;
    $mtd: "stefan_boltzmann_flux"(float64 temp_K, float64 emissivity <- 1.0) -> float64;
}

$cls: "StatMechEngine" {
    $mtd: "canonical_partition_thermo"(&$arr[float64] energy_levels_J, &$arr[u64] degeneracies, float64 T_K) -> (float64 Z, float64 mean_E_J, float64 helmholtz_F_J, float64 entropy_S_J_K);
    $mtd: "fermi_dirac_occ"(float64 energy_J, float64 chem_pot_mu_J, float64 T_K) -> float64;
    $mtd: "bose_einstein_occ"(float64 energy_J, float64 chem_pot_mu_J, float64 T_K) -> float64;
}

$export: {
    EosKind, ThermoProcess, ThermoState, EquationOfState,
    GibbsHelmholtz, StatMechEngine, ThermodynamicCycleType, EquationOfStateModel,
    SteamTableIapws97, PsychrometricState, CombustionReactionSpec, StatisticalPartitionEngine,
    ThermodynamicsError, $state_thermo_reservoir_uninitialized, $state_thermo_isentropic_compression, $state_thermo_isobaric_heat_addition,
    $state_thermo_isentropic_expansion, $state_thermo_isochoric_heat_rejection, $state_thermo_equilibrium_converged, $state_thermo_second_law_violation,
    ThermodynamicCycleStateMachine, simulate_rankine_brayton_cycle
};
```

---

# 2. POWER CYCLES, IAPWS-IF97 STEAM TABLES, PSYCHROMETRICS & COMBUSTION (`$std::science::thermodynamics::cycles`)

## 1. Real-Gas Equations of State, Power/Refrigeration Cycles & Psychrometrics
- **Cubic & Multiparameter Equations of State (`EquationOfStateModel`)**: Ideal Gas, Van der Waals, **Redlich–Kwong (`RK`)**, **Soave–Redlich–Kwong (`SRK`)**, **Peng–Robinson (`PR`)** with acentric factor $\omega$, fugacity coefficient $\varphi_i$, compressibility factor $Z$-roots via analytical depressed cubic, and **IAPWS-IF97 Water/Steam Properties** ($h, s, v, c_p, x_{\text{quality}}$ across subcooled, two-phase dome, superheated, and supercritical regions).
- **Thermodynamic Power & Refrigeration Cycles (`ThermodynamicCycleType`)**: **Carnot**, **Otto** ($\eta = 1 - r^{1-\gamma}$), **Diesel**, **Brayton Gas Turbine** (with regeneration, intercooling, and reheat), **Rankine Vapor Power Cycle**, and **Vapor-Compression Refrigeration / Heat Pump** (`COP`), plus **Exergy / Availability Destruction** ($\dot{X}_{\text{dest}} = T_0 \dot{S}_{\text{gen}} \ge 0$).
- **Psychrometrics & Chemical Equilibrium Combustion**: Dry-bulb, wet-bulb, and dew-point temperatures, relative humidity $\phi$, humidity ratio $\omega_{\text{hum}}$, moist-air enthalpy, adiabatic flame temperature ($T_{\text{ad}}$), and Gibbs free energy minimization ($\Delta G^\circ = -R T \ln K_p$).

```vetra
$enum: ThermodynamicCycleType { Carnot, Otto, Diesel, DualCombustion, BraytonSimple, BraytonRegenerative, RankineSuperheat, VaporCompression }
$enum: EquationOfStateModel   { IdealGas, VanDerWaals, RedlichKwong, SoaveRedlichKwong, PengRobinson, IapwsIf97Steam }
@error_band("E12540..E12559")
$enum: ThermodynamicsError    { NegativeAbsoluteTemperature, SecondLawEntropyDecrease, SupercriticalPhaseAmbiguity, NonConvergentFlashCalculation }

$struct: FluidCriticalProps {
    $string substance_name;
    float64 tc_K;
    float64 pc_Pa;
    float64 acentric_omega;
    float64 molar_mass_kg_mol;
}

$struct: PsychrometricState {
    float64 dry_bulb_K;
    float64 wet_bulb_K;
    float64 dew_point_K;
    float64 relative_humidity_0_1;
    float64 humidity_ratio_kg_kgda;
    float64 specific_enthalpy_J_kgda;
}

$struct: CyclePerformanceReport {
    ThermodynamicCycleType cycle_type;
    float64 thermal_efficiency_eta;
    float64 net_specific_work_J_kg;
    float64 back_work_ratio;
    float64 exergy_destruction_J_kg;
}

$cls: "PowerCycleAndEosSolver" {
    $mtd: "peng_robinson_pressure_Pa"(float64 T_K, float64 v_m3_mol, &FluidCriticalProps fluid) -> Result[float64, ThermodynamicsError];
    $mtd: "peng_robinson_compressibility_Z"(float64 T_K, float64 P_Pa, &FluidCriticalProps fluid) -> Arr[float64:3];
    $mtd: "otto_cycle_efficiency"(float64 compression_ratio_r, float64 gamma_cp_cv) -> float64;
    $mtd: "diesel_cycle_efficiency"(float64 compression_ratio_r, float64 cutoff_ratio_rc, float64 gamma_cp_cv) -> float64;
    $mtd: "brayton_cycle_analyze"(float64 t_inlet_K, float64 t_turbine_max_K, float64 pressure_ratio_rp, float64 eta_comp <- 0.88, float64 eta_turb <- 0.92) -> Result[CyclePerformanceReport, ThermodynamicsError];
    $mtd: "psychrometric_chart_point"(float64 dry_bulb_K, float64 rel_humidity_0_1, float64 p_atm_Pa <- 101325.0) -> PsychrometricState;
    $mtd: "exergy_flow_specific_J_kg"(float64 h_J_kg, float64 s_J_kgK, float64 h0_dead_J_kg, float64 s0_dead_J_kgK, float64 T0_dead_K <- 298.15) -> float64;
}

$cls: "StatisticalPartitionEngine" {
    $mtd: "canonical_partition_Z"(&$arr[float64] energy_levels_J, &$arr[u64] degeneracies_g, float64 T_K) -> float64;
    $mtd: "helmholtz_free_energy_from_Z"(float64 Z_partition, float64 T_K) -> float64;
    $mtd: "debye_heat_capacity_molar"(float64 T_K, float64 debye_temp_thetaD_K) -> float64;
}
```

---

# 3. THERMODYNAMIC CYCLE PIPELINE & FORMAL `$stmac` SPECIFICATION

```vetra
$struct: $state_thermo_reservoir_uninitialized {
    u64 cycle_id;
}

$struct: $state_thermo_isentropic_compression {
    float64 p_in_Pa;
    float64 p_out_Pa;
    float64 work_in_J_kg;
}

$struct: $state_thermo_isobaric_heat_addition {
    float64 t_combustor_out_K;
    float64 heat_in_qH_J_kg;
}

$struct: $state_thermo_isentropic_expansion {
    float64 t_turbine_out_K;
    float64 work_out_J_kg;
}

$struct: $state_thermo_isochoric_heat_rejection {
    float64 heat_rejected_qL_J_kg;
    float64 entropy_gen_J_kgK;
}

$struct: $state_thermo_equilibrium_converged {
    CyclePerformanceReport report;
}

$struct: $state_thermo_second_law_violation {
    ThermodynamicsError error_code;
    float64 invalid_entropy_gen;
}

$stmac: ThermodynamicCycleStateMachine {
    $states: {
        $state_thermo_reservoir_uninitialized,
        $state_thermo_isentropic_compression,
        $state_thermo_isobaric_heat_addition,
        $state_thermo_isentropic_expansion,
        $state_thermo_isochoric_heat_rejection,
        $state_thermo_equilibrium_converged,
        $state_thermo_second_law_violation
    };
    $initial: $state_thermo_reservoir_uninitialized;
    $terminal: { $state_thermo_equilibrium_converged, $state_thermo_second_law_violation };

    $trans: $state_thermo_reservoir_uninitialized -> $state_thermo_isentropic_compression : "induct_working_fluid_state_1";
    $trans: $state_thermo_isentropic_compression -> $state_thermo_isobaric_heat_addition : "compress_state_1_to_2s";
    $trans: $state_thermo_isobaric_heat_addition -> $state_thermo_isentropic_expansion : "combust_isobaric_state_2_to_3";
    $trans: $state_thermo_isentropic_expansion -> $state_thermo_isochoric_heat_rejection : "expand_turbine_state_3_to_4s";
    $trans: $state_thermo_isochoric_heat_rejection -> $state_thermo_second_law_violation : "clausius_inequality_violated";
    $trans: $state_thermo_isochoric_heat_rejection -> $state_thermo_equilibrium_converged : "close_cycle_and_verify_exergy";
}

$@Hod: "vmem_tier"($tier0_cache)
$fn: "simulate_rankine_brayton_cycle"(float64 t_min_K, float64 t_max_K, float64 rp) -> Result[CyclePerformanceReport, ThermodynamicsError] {
    $if (t_min_K <= 0.0 || t_max_K <= t_min_K) {
        $ret Err(ThermodynamicsError::NegativeAbsoluteTemperature);
    }
    $ret PowerCycleAndEosSolver::brayton_cycle_analyze(t_min_K, t_max_K, rp, 0.88, 0.92);
}
```

---

# 4. END-TO-END WORKED EXAMPLE (`.vtra`)

```vetra
$import: {
    ThermodynamicsAndHeat, PowerCycleAndEosSolver, StatisticalPartitionEngine
} $from "$std::science::thermodynamics";

$fn: "entry_thermodynamics_demo"() -> i32 {
    # 1. Gas-turbine Brayton cycle with pressure ratio 18:1 and T_max = 1650 K
    CyclePerformanceReport brayton <- PowerCycleAndEosSolver::brayton_cycle_analyze(300.0, 1650.0, 18.0, 0.89, 0.93).unwrap();

    # 2. Debye molar heat capacity of diamond (Theta_D = 2230 K) at room temperature
    float64 cv_diamond <- StatisticalPartitionEngine::debye_heat_capacity_molar(298.15, 2230.0);

    # 3. 1D transient heat conduction over 128 spatial nodes
    $arr[float64] T_profile <- ThermodynamicsAndHeat::solve_heat_equation_1d([400.0, 350.0, 300.0, 300.0], 1.11e-4, 0.01, 0.1, 100u);
    $ret 0;
}
```

---

# 5. COMPLETE API REFERENCE ADDENDUM — STEAM TABLES, HEAT EQUATION, EDGE CASES & BENCHMARKS

## 1. Missing Structs & Classes (`SteamTableIapws97`, `CombustionReactionSpec`, `ThermodynamicsAndHeat`)

```vetra
$struct: CombustionReactionSpec {
    $arr[$string] reactants;
    $arr[$string] products;
    $arr[float64] stoich_coeffs;
    float64 equivalence_ratio_phi;
    float64 std_enthalpy_comb_J_mol;
}

$cls: "SteamTableIapws97" {
    $mtd: "region_properties_pt"(float64 pressure_Pa, float64 temp_K) -> Result[ThermoState, ThermodynamicsError];
    $mtd: "saturation_pressure_t"(float64 temp_K) -> Result[float64, ThermodynamicsError]; # 273.16 K .. 647.096 K
    $mtd: "saturation_temperature_p"(float64 pressure_Pa) -> Result[float64, ThermodynamicsError];
    $mtd: "two_phase_quality"(float64 pressure_Pa, float64 enthalpy_h_J_kg) -> Result[(float64 quality_x, float64 entropy_s), ThermodynamicsError];
}

$cls: "ThermodynamicsAndHeat" {
    $mtd: "solve_heat_equation_1d"(&$arr[float64] u0_K, float64 alpha_m2_s, float64 dx_m, float64 dt_s, u32 steps) -> $arr[float64];
    $mtd: "fourier_conduction_flux"(float64 k_W_mK, &$arr[float64] grad_T) -> $arr[float64];
    $mtd: "wien_peak_wavelength_m"(float64 temp_K) -> Result[float64, ThermodynamicsError];
}
```

## 2. Edge Cases, Thread-Safety, Memory Ownership & Testing

| Condition / Operation | Behaviour / `ThermodynamicsError` | Notes |
| :--- | :--- | :--- |
| `T_K <= 0.0` in any EOS, Carnot, or statistical function | `Err(ThermodynamicsError::NegativeAbsoluteTemperature)` | Third Law / Kelvin scale boundary |
| `carnot_efficiency(T_cold, T_hot)` with `T_cold > T_hot` | Clamped or `Err(SecondLawEntropyDecrease)` | Physical heat engine requires `0 < T_cold < T_hot` |
| `bose_einstein_occ(E, mu, T)` with `E <= mu` | Returns `+Inf` at `E == mu` (BEC onset) | Boson chemical potential satisfies `mu <= E_ground` |

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `ThermodynamicsError` -> `@error_band("E12540..E12559")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

- **Thread-Safety & Ownership**: `EquationOfState`, `GibbsHelmholtz`, `SteamTableIapws97`, and `PowerCycleAndEosSolver` are stateless & `$sync`-safe; 1D heat equation workspaces reside in `$vmem.$tier0_cache`.

```vetra
$test: "science_thermo_carnot_and_gibbs_smoke" {
    assert_true(abs(EquationOfState::carnot_efficiency(300.0, 600.0) - 0.5) < 1e-12);
    $var: float64 dg <- GibbsHelmholtz::delta_g(-10000.0, 300.0, -20.0);
    assert_true(abs(dg - (-4000.0)) < 1e-12);
    assert_true(simulate_rankine_brayton_cycle(-10.0, 500.0, 10.0).is_err());
}
```

