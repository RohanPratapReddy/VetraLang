# SCIENCE PACKAGE MEMBER: THERMODYNAMICS, GIBBS FREE ENERGY, HEAT & STATMECH ($std::science::thermodynamics, statmech)

- **NOTE**: Member #4 of the **`std-science`** Standard Library Package ([`std-science-library.md`](std-science-library.md), `$default` scope). Defines `$std::science::thermodynamics` and `$std::science::statmech`.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form; no dunder identifiers appear in user-facing examples.
- **NOTE (execution model)**: every function in this library is pure-local `COMPUTE` (no I/O, no scheduling point, no SYNC-GATE) unless Section 9.1 marks it `ASYNC`. Long-running solvers (flash, chemical equilibrium, PDE time stepping, Monte Carlo) expose a `*_async` twin returning `$handle[Result[T, ThermodynamicsError]]` that completes via `$intr_cycle` and yields to the `$tc` between work chunks. Tables in IF97 and NASA-polynomial data are read-only `$tier2_dram` mappings shared by all routines.
- **NOTE (units)**: SI throughout; suffixes in field names carry the unit (`_K`, `_Pa`, `_J_mol`, `_J_kgK`). Molar quantities are per mole, specific quantities per kg. Temperatures are absolute (Kelvin, ITS-90); there is no Celsius entry point except the explicit `celsius_to_K` helper.

## Table of Contents

1. Equations of State, Heat, Gibbs/Helmholtz Potentials & Cycles
2. Statistical Mechanics & Partition Functions
3. Power Cycles, IAPWS-IF97 Steam Tables, Psychrometrics & Combustion
4. Thermodynamic Cycle Pipeline & Formal `$stmac` Specification
5. End-to-End Worked Example
6. Steam Tables, Heat Equation & Remaining Types
7. Mixtures, Fugacity, Flash, Chemical Equilibrium & NASA Polynomials (new)
8. Heat Transfer Correlations, Exchangers & Radiation (new)
9. Error Model, Execution Classes, Edge Cases, Thread-Safety, Testing & `$export`
10. Upstream Parity Table and Migration (C/C++/Java/Python/Rust -> Vetra)

---

# 1. EQUATIONS OF STATE, HEAT, GIBBS/HELMHOLTZ POTENTIALS & CYCLES (`$std::science::thermodynamics`)

| Thermodynamic Feature | Governing Equations & Physical Models | Key Functions / Methods |
| :--- | :--- | :--- |
| **Equations of State (`EOS`)** | Ideal Gas ($PV=nRT$), **Van der Waals**, **Redlich–Kwong**, **Peng–Robinson**, Virial + Critical Compressibility $Z_c$ | `solve_eos_pressure`, `solve_eos_molar_volume` |
| **First Law & Thermodynamic Potentials** | Heat $Q$, Work $W=\int PdV$, **Internal Energy $U$**, **Enthalpy $H=U+PV$**, **Helmholtz Free Energy $F=U-TS$**, **Gibbs Free Energy $G=H-TS$**, **Maxwell Relations**, **Gibbs–Helmholtz**, Chemical Potential $\mu_i$, Equilibrium $K_{eq}=e^{-\Delta G^\circ/RT}$ | `GibbsHelmholtz::delta_g`, `chemical_potential`, `equilibrium_constant_keq`, `clausius_clapeyron_vapor_p` |
| **Processes & Heat Engine Cycles** | `Isothermal`, `Isobaric`, `Isochoric`, `Adiabatic` ($PV^\gamma=\text{const}$), `Polytropic`, `Carnot`, `Otto`, `Diesel`, `Brayton`, `Rankine`, Refrigeration `COP` | `process_step`, `cycle_efficiency` |
| **Heat Transfer & Radiation** | **Fourier Conduction** ($\mathbf{q}=-k\nabla T$), **Convection** ($h(T_s-T_\infty)$), **Planck Blackbody** $B_\lambda(T)$, **Stefan–Boltzmann** ($\sigma T^4$), **Wien** ($\lambda_{\max}T=b$) | `solve_heat_conduction_pde`, `planck_spectral_radiance`, `stefan_boltzmann_flux` |

## 1.1 Physical constants used (SI-2019 exact values; same values as `$std::science::constants`, CODATA-2022)

| Symbol | Value | `$std::science::constants` name |
| :--- | :--- | :--- |
| $k_B$ | `1.380649e-23` J/K (exact) | `K_BOLTZMANN` |
| $N_A$ | `6.02214076e23` 1/mol (exact) | `N_AVOGADRO` |
| $R = N_A k_B$ | `8.314462618153...` J/(mol K) | `R_GAS` |
| $\sigma = \pi^2 k_B^4 / (60 \hbar^3 c^2)$ | `5.670374419e-8` W/(m² K⁴) | `SIGMA_SB` |
| $h$ | `6.62607015e-34` J s (exact) | `H_PLANCK` |
| $c$ | `299792458` m/s (exact) | `C_LIGHT` |
| Wien displacement $b$ | `2.897771955e-3` m K | `WIEN_B` |
| Standard pressure | `101325` Pa (atm) / `1e5` Pa (bar, IUPAC standard state) | `P_ATM`, `P_STD_BAR` |
| Triple point of water | `273.16` K, `611.657` Pa | `T_TRIPLE_H2O`, `P_TRIPLE_H2O` |

## 1.2 Cubic EOS parameter table (closed forms implemented by `EquationOfState`)

| Model | $P(T,v)$ | $a$ | $b$ | $\alpha(T_r)$ |
| :--- | :--- | :--- | :--- | :--- |
| Ideal gas | $RT/v$ | - | - | - |
| Van der Waals | $\dfrac{RT}{v-b}-\dfrac{a}{v^2}$ | $\dfrac{27R^2T_c^2}{64P_c}$ | $\dfrac{RT_c}{8P_c}$ | 1 |
| Redlich–Kwong | $\dfrac{RT}{v-b}-\dfrac{a}{\sqrt{T}\,v(v+b)}$ | $0.42748\dfrac{R^2T_c^{2.5}}{P_c}$ | $0.08664\dfrac{RT_c}{P_c}$ | $T_r^{-1/2}$ |
| Soave–Redlich–Kwong | $\dfrac{RT}{v-b}-\dfrac{a\alpha}{v(v+b)}$ | $0.42748\dfrac{R^2T_c^2}{P_c}$ | $0.08664\dfrac{RT_c}{P_c}$ | $[1+m(1-\sqrt{T_r})]^2$, $m=0.480+1.574\omega-0.176\omega^2$ |
| Peng–Robinson (1976) | $\dfrac{RT}{v-b}-\dfrac{a\alpha}{v^2+2bv-b^2}$ | $0.45724\dfrac{R^2T_c^2}{P_c}$ | $0.07780\dfrac{RT_c}{P_c}$ | $[1+\kappa(1-\sqrt{T_r})]^2$, $\kappa=0.37464+1.54226\omega-0.26992\omega^2$ ($\omega>0.49$: $\kappa=0.379642+1.48503\omega-0.164423\omega^2+0.016666\omega^3$) |
| Virial (truncated at $B$) | $\dfrac{RT}{v}\left(1+\dfrac{B}{v}\right)$ | Tsonopoulos $B(T)$ correlation | - | - |

Critical compressibility: ideal $Z_c$ is undefined; VdW $Z_c=3/8=0.375$, RK/SRK $Z_c=1/3$, PR $Z_c=0.3074$. Compressibility roots are the roots of the cubic $Z^3+c_2Z^2+c_1Z+c_0=0$ in $Z=Pv/RT$ solved with the trigonometric/Cardano closed form (`depressed_cubic_roots`): one real root above the critical isotherm or in a single-phase region, three real roots inside the spinodal region (smallest = liquid, largest = vapour, middle = unphysical).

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
    $mtd: "carnot_efficiency"(float64 T_cold_K, float64 T_hot_K) -> Result[float64, ThermodynamicsError];
    $mtd: "solve_eos_pressure"(EosKind kind, float64 T_K, float64 v_molar, &FluidCriticalProps fluid) -> Result[float64, ThermodynamicsError];
    $mtd: "solve_eos_molar_volume"(EosKind kind, float64 T_K, float64 P_Pa, &FluidCriticalProps fluid) -> Result[(float64 v_liquid, float64 v_vapour), ThermodynamicsError];
    $mtd: "celsius_to_K"(float64 t_celsius) -> Result[float64, ThermodynamicsError];
}

$cls: "GibbsHelmholtz" {
    $mtd: "delta_g"(float64 delta_h_J, float64 temp_K, float64 delta_s_J_K) -> float64; # dG = dH - T dS
    $mtd: "helmholtz_f"(float64 U_J, float64 temp_K, float64 S_J_K) -> float64;         # F = U - T S
    $mtd: "equilibrium_constant_keq"(float64 delta_g_std_J, float64 temp_K) -> float64;
    $mtd: "clausius_clapeyron_p2"(float64 p1_Pa, float64 T1_K, float64 T2_K, float64 dH_vap_J_mol) -> float64;
    $mtd: "planck_spectral_radiance"(float64 wavelength_m, float64 temp_K) -> float64;
    $mtd: "stefan_boltzmann_flux"(float64 temp_K, float64 emissivity <- 1.0) -> float64;
    $mtd: "chemical_potential"(float64 mu_std_J_mol, float64 temp_K, float64 activity_or_fugacity_ratio) -> float64;  # mu = mu0 + RT ln a
    $mtd: "vant_hoff_keq2"(float64 keq1, float64 T1_K, float64 T2_K, float64 delta_h_std_J_mol) -> float64;          # integrated van 't Hoff, constant dH
    $mtd: "joule_thomson_coefficient"(EosKind kind, float64 T_K, float64 P_Pa, &FluidCriticalProps fluid) -> Result[float64, ThermodynamicsError]; # (dT/dP)_H, K/Pa
}

$cls: "StatMechEngine" {
    $mtd: "canonical_partition_thermo"(&$arr[float64] energy_levels_J, &$arr[u64] degeneracies, float64 T_K) -> (float64 Z, float64 mean_E_J, float64 helmholtz_F_J, float64 entropy_S_J_K);
    $mtd: "fermi_dirac_occ"(float64 energy_J, float64 chem_pot_mu_J, float64 T_K) -> float64;
    $mtd: "bose_einstein_occ"(float64 energy_J, float64 chem_pot_mu_J, float64 T_K) -> float64;
}
```

### 1.3 Maxwell relations, thermodynamic potentials and derived response functions

| Potential | Differential | Maxwell relation | Derived functions provided |
| :--- | :--- | :--- | :--- |
| $U(S,V)$ | $dU=TdS-PdV$ | $(\partial T/\partial V)_S=-(\partial P/\partial S)_V$ | `isentropic_bulk_modulus`, `speed_of_sound` |
| $H(S,P)$ | $dH=TdS+VdP$ | $(\partial T/\partial P)_S=(\partial V/\partial S)_P$ | `joule_thomson_coefficient` |
| $F(T,V)$ | $dF=-SdT-PdV$ | $(\partial S/\partial V)_T=(\partial P/\partial T)_V$ | `isothermal_compressibility` $\kappa_T$ |
| $G(T,P)$ | $dG=-SdT+VdP$ | $(\partial S/\partial P)_T=-(\partial V/\partial T)_P$ | `thermal_expansion_beta`, `cp_minus_cv` |

Identity used by `cp_minus_cv`: $C_P-C_V=T V\beta^2/\kappa_T$ (exact for every EOS; for an ideal gas $=R$ per mole). Residual-property route for real fluids (departure functions): $h^R=RT(Z-1)+\int_\infty^v \bigl[T(\partial P/\partial T)_v-P\bigr]dv$, $s^R=\int_\infty^v[(\partial P/\partial T)_v-R/v]dv+R\ln Z$; the cubic EOS closed forms for PR are $h^R=RT(Z-1)+\dfrac{T\,da\alpha/dT-a\alpha}{2\sqrt2\,b}\ln\dfrac{Z+(1+\sqrt2)B}{Z+(1-\sqrt2)B}$ with $B=bP/RT$.

---

# 2. STATISTICAL MECHANICS & PARTITION FUNCTIONS (`$std::science::statmech`)

- **Microcanonical / Canonical / Grand Canonical**: Discrete & continuous partition functions $Z = \sum g_i e^{-E_i/k_B T}$, Free Energy $F = -k_B T \ln Z$, Entropy $S = -k_B \sum p_i \ln p_i$, **Maxwell–Boltzmann** speed distribution, **Fermi–Dirac** & **Bose–Einstein** quantum occupation statistics, and **Debye** phonon heat capacity.

## 2.1 Ensembles and closed forms

| Ensemble | Weight / potential | Fluctuation identity | API |
| :--- | :--- | :--- | :--- |
| Microcanonical $(N,V,E)$ | $S=k_B\ln\Omega$ | - | `microcanonical_entropy(omega_log)` |
| Canonical $(N,V,T)$ | $p_i=g_ie^{-E_i/k_BT}/Z$, $F=-k_BT\ln Z$ | $\langle(\Delta E)^2\rangle=k_BT^2C_V$ | `canonical_partition_thermo` |
| Grand canonical $(\mu,V,T)$ | $\Xi=\sum_N e^{\mu N/k_BT}Z_N$, $\Omega=-k_BT\ln\Xi$ | $\langle(\Delta N)^2\rangle=k_BT(\partial\langle N\rangle/\partial\mu)$ | `grand_canonical_partition` |

Numerics: partition sums are evaluated as $Z=e^{-E_{\min}/k_BT}\sum g_i e^{-(E_i-E_{\min})/k_BT}$ (log-sum-exp shift) so that no term overflows; `ln_z` is returned alongside `Z` because $Z$ itself overflows `float64` for more than ~700 effective states at $\beta E\approx1$.

## 2.2 Closed-form models

| Model | Formula | API |
| :--- | :--- | :--- |
| Maxwell–Boltzmann speeds | $f(v)=4\pi(m/2\pi k_BT)^{3/2}v^2e^{-mv^2/2k_BT}$; $v_{mp}=\sqrt{2k_BT/m}$, $\bar v=\sqrt{8k_BT/\pi m}$, $v_{rms}=\sqrt{3k_BT/m}$ | `mb_speed_pdf`, `mb_characteristic_speeds` |
| Ideal-gas translational entropy (Sackur–Tetrode) | $S/Nk_B=\ln\bigl[\tfrac{V}{N}(2\pi mk_BT/h^2)^{3/2}\bigr]+5/2$ | `sackur_tetrode_entropy` |
| Rigid rotor / harmonic oscillator | $q_{rot}=T/(\sigma\Theta_{rot})$ (high-T), $q_{vib}=[2\sinh(\Theta_v/2T)]^{-1}$ | `rotational_partition_q`, `vibrational_partition_q` |
| Einstein solid | $C_V=3Nk_B(\Theta_E/T)^2e^{\Theta_E/T}/(e^{\Theta_E/T}-1)^2$ | `einstein_heat_capacity_molar` |
| Debye solid | $C_V=9Nk_B(T/\Theta_D)^3\int_0^{\Theta_D/T}x^4e^x/(e^x-1)^2dx$; $T\ll\Theta_D$: $\tfrac{12\pi^4}{5}Nk_B(T/\Theta_D)^3$ | `debye_heat_capacity_molar` |
| Planck oscillator / blackbody | $u(\nu)=\tfrac{8\pi h\nu^3}{c^3}(e^{h\nu/k_BT}-1)^{-1}$ | `planck_spectral_radiance` |
| Ideal Fermi gas | $E_F=\tfrac{\hbar^2}{2m}(3\pi^2 n)^{2/3}$, Sommerfeld $C_V=\tfrac{\pi^2}{2}Nk_B(T/T_F)$ | `fermi_energy_J`, `sommerfeld_heat_capacity` |
| Ideal Bose gas | $T_c=\tfrac{2\pi\hbar^2}{mk_B}\bigl(n/\zeta(3/2)\bigr)^{2/3}$, $\zeta(3/2)\approx2.612$ | `bec_critical_temperature` |
| 2D Ising model (Onsager) | $T_c=2J/(k_B\ln(1+\sqrt2))\approx2.269\,J/k_B$ | `ising2d_onsager_tc`, `IsingMetropolis` (Monte Carlo) |

Debye integral: evaluated by 64-point Gauss–Legendre on $[0,\min(\Theta_D/T,\,25)]$ (integrand decays as $x^4e^{-x}$; tail beyond 25 contributes $<10^{-7}$ relative) with the low-$T$ asymptotic used for $T<\Theta_D/50$. Result is accurate to $<10^{-10}$ relative.

```vetra
$struct: IsingConfig {
    u32 lattice_L;                 # L x L periodic square lattice
    float64 coupling_J;            # J > 0 ferromagnetic (units of energy)
    float64 field_h;               # external field
    float64 temp_K;
    u64 sweeps;
    u64 seed;                      # SplitMix64-seeded xoshiro256**
}

$struct: IsingResult {
    float64 energy_per_spin;
    float64 magnetisation_abs;
    float64 specific_heat;         # from energy variance
    float64 susceptibility;
}

$cls: "IsingMetropolis" {
    $mtd: "run"(&IsingConfig cfg) -> Result[IsingResult, ThermodynamicsError];                                # COMPUTE
    $mtd: "run_async"(&IsingConfig cfg) -> $handle[Result[IsingResult, ThermodynamicsError]];               # ASYNC, 64-sweep chunks
}

$cls: "StatMechTables" {
    $mtd: "mb_characteristic_speeds"(float64 T_K, float64 molar_mass_kg_mol) -> (float64 v_mp, float64 v_mean, float64 v_rms);
    $mtd: "sackur_tetrode_entropy"(float64 T_K, float64 V_m3, float64 N_particles, float64 mass_kg) -> Result[float64, ThermodynamicsError];
    $mtd: "einstein_heat_capacity_molar"(float64 T_K, float64 theta_E_K) -> Result[float64, ThermodynamicsError];
    $mtd: "fermi_energy_J"(float64 number_density_m3, float64 mass_kg) -> float64;
    $mtd: "bec_critical_temperature"(float64 number_density_m3, float64 mass_kg) -> float64;
    $mtd: "ising2d_onsager_tc"(float64 coupling_J) -> float64;
}
```

---

# 3. POWER CYCLES, IAPWS-IF97 STEAM TABLES, PSYCHROMETRICS & COMBUSTION (`$std::science::thermodynamics::cycles`)

## 3.1 Real-Gas Equations of State, Power/Refrigeration Cycles & Psychrometrics

- **Cubic & Multiparameter Equations of State (`EquationOfStateModel`)**: Ideal Gas, Van der Waals, **Redlich–Kwong (`RK`)**, **Soave–Redlich–Kwong (`SRK`)**, **Peng–Robinson (`PR`)** with acentric factor $\omega$, fugacity coefficient $\varphi_i$, compressibility factor $Z$-roots via analytical depressed cubic, and **IAPWS-IF97 Water/Steam Properties** ($h, s, v, c_p, x_{\text{quality}}$ across subcooled, two-phase dome, superheated, and supercritical regions).
- **Thermodynamic Power & Refrigeration Cycles (`ThermodynamicCycleType`)**: **Carnot**, **Otto** ($\eta = 1 - r^{1-\gamma}$), **Diesel**, **Brayton Gas Turbine** (with regeneration, intercooling, and reheat), **Rankine Vapor Power Cycle**, and **Vapor-Compression Refrigeration / Heat Pump** (`COP`), plus **Exergy / Availability Destruction** ($\dot{X}_{\text{dest}} = T_0 \dot{S}_{\text{gen}} \ge 0$).
- **Psychrometrics & Chemical Equilibrium Combustion**: Dry-bulb, wet-bulb, and dew-point temperatures, relative humidity $\phi$, humidity ratio $\omega_{\text{hum}}$, moist-air enthalpy, adiabatic flame temperature ($T_{\text{ad}}$), and Gibbs free energy minimization ($\Delta G^\circ = -R T \ln K_p$).

## 3.2 Cycle efficiency closed forms

| Cycle | Ideal efficiency | Notes |
| :--- | :--- | :--- |
| Carnot | $1-T_C/T_H$ | upper bound for every cycle between two reservoirs; `COP_ref=T_C/(T_H-T_C)`, `COP_hp=T_H/(T_H-T_C)` |
| Otto | $1-r^{1-\gamma}$ | $r=v_1/v_2$ compression ratio |
| Diesel | $1-\dfrac{1}{r^{\gamma-1}}\dfrac{r_c^\gamma-1}{\gamma(r_c-1)}$ | $r_c=v_3/v_2$ cutoff ratio; $r_c\to1$ recovers Otto |
| Dual (Sabathé) | $1-\dfrac{1}{r^{\gamma-1}}\dfrac{\alpha r_c^\gamma-1}{(\alpha-1)+\alpha\gamma(r_c-1)}$ | $\alpha=P_3/P_2$ pressure ratio during constant-volume heat addition |
| Brayton (simple, ideal) | $1-r_p^{-(\gamma-1)/\gamma}$ | heat rejection is **isobaric** (constant pressure), not isochoric |
| Brayton (real) | $\eta=\dfrac{c_p(T_3-T_4)-c_p(T_2-T_1)}{c_p(T_3-T_2)}$ with $T_{2}=T_1\bigl[1+(r_p^{(\gamma-1)/\gamma}-1)/\eta_c\bigr]$, $T_{4}=T_3\bigl[1-\eta_t(1-r_p^{-(\gamma-1)/\gamma})\bigr]$ | back-work ratio $bwr=w_c/w_t$ |
| Brayton regenerative | $\eta=1-\dfrac{T_1}{T_3}r_p^{(\gamma-1)/\gamma}$ (ideal, $\epsilon_{reg}=1$) | effectiveness $\epsilon_{reg}=(h_x-h_2)/(h_4-h_2)$ |
| Rankine | $\eta=\dfrac{(h_3-h_4)-(h_2-h_1)}{h_3-h_2}$ | enthalpies from `SteamTableIapws97`; pump work $w_p\approx v_1(P_2-P_1)$ |

The exergy balance used for `exergy_flow_specific_J_kg` is $\psi=(h-h_0)-T_0(s-s_0)$ (flow exergy neglecting kinetic/potential terms); `exergy_destruction = T_0 * s_gen`.

```vetra
$enum: ThermodynamicCycleType { Carnot, Otto, Diesel, DualCombustion, BraytonSimple, BraytonRegenerative, RankineSuperheat, VaporCompression }
$enum: EquationOfStateModel   { IdealGas, VanDerWaals, RedlichKwong, SoaveRedlichKwong, PengRobinson, IapwsIf97Steam }
```

Error enum: see Section 9 (`ThermodynamicsError`, `@error_band("E12540..E12559")`).

```vetra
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
    $mtd: "dual_cycle_efficiency"(float64 compression_ratio_r, float64 cutoff_ratio_rc, float64 pressure_ratio_alpha, float64 gamma_cp_cv) -> float64;
    $mtd: "brayton_cycle_analyze"(float64 t_inlet_K, float64 t_turbine_max_K, float64 pressure_ratio_rp, float64 eta_comp <- 0.88, float64 eta_turb <- 0.92) -> Result[CyclePerformanceReport, ThermodynamicsError];
    $mtd: "brayton_regenerative_analyze"(float64 t_inlet_K, float64 t_turbine_max_K, float64 pressure_ratio_rp, float64 eta_comp, float64 eta_turb, float64 regen_effectiveness) -> Result[CyclePerformanceReport, ThermodynamicsError];
    $mtd: "rankine_cycle_analyze"(float64 p_boiler_Pa, float64 t_superheat_K, float64 p_condenser_Pa, float64 eta_pump <- 0.85, float64 eta_turb <- 0.87) -> Result[CyclePerformanceReport, ThermodynamicsError];
    $mtd: "vapor_compression_cop"(float64 t_evap_K, float64 t_cond_K, float64 eta_comp_isentropic <- 0.75) -> Result[float64, ThermodynamicsError];
    $mtd: "psychrometric_chart_point"(float64 dry_bulb_K, float64 rel_humidity_0_1, float64 p_atm_Pa <- 101325.0) -> PsychrometricState;
    $mtd: "exergy_flow_specific_J_kg"(float64 h_J_kg, float64 s_J_kgK, float64 h0_dead_J_kg, float64 s0_dead_J_kgK, float64 T0_dead_K <- 298.15) -> float64;
}

$cls: "StatisticalPartitionEngine" {
    $mtd: "canonical_partition_Z"(&$arr[float64] energy_levels_J, &$arr[u64] degeneracies_g, float64 T_K) -> float64;
    $mtd: "helmholtz_free_energy_from_Z"(float64 Z_partition, float64 T_K) -> float64;
    $mtd: "debye_heat_capacity_molar"(float64 T_K, float64 debye_temp_thetaD_K) -> float64;
}
```

## 3.3 Psychrometric relations

- Saturation vapour pressure of water over liquid: Hyland–Wexler/IAPWS-95 correlation inside `[273.16, 647.096] K` (shared with `SteamTableIapws97::saturation_pressure_t`); over ice below the triple point the Murphy–Koop (2005) form is used. The 7-term Magnus approximation $P_s=611.2\,e^{17.62\,t/(243.12+t)}$ Pa ($t$ in degC) is exposed as `magnus_saturation_pressure` for embedded use (error $<0.3\%$ over $-45..60$ degC).
- Humidity ratio $\omega=0.62198\,P_v/(P-P_v)$, $P_v=\phi P_s(T_{db})$. Enthalpy $h=1.006\,t+\omega(2501+1.86\,t)$ kJ/kg dry air ($t$ in degC; the API returns J/kg).
- Wet-bulb temperature has no closed form: solved by Newton on $\omega(T_{wb})\,\bigl(2501-2.326T_{wb}\bigr)-1.006(T_{db}-T_{wb})=\omega\,(2501+1.86\,T_{db}-4.186\,T_{wb})$ in 6-8 iterations (tolerance `1e-8` K). Dew point: invert $P_s(T_{dp})=P_v$ by Newton on $\ln P_s$.

---

# 4. THERMODYNAMIC CYCLE PIPELINE & FORMAL `$stmac` SPECIFICATION

> **Correction (round 2)**: the Brayton cycle rejects heat at constant *pressure*; the former state `$state_thermo_isochoric_heat_rejection` was a misnomer and is now `$state_thermo_isobaric_heat_rejection`. The Otto/Diesel (reciprocating) pipelines use the same state set with the heat-addition/rejection kinds supplied by the cycle type in the transition payload.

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

$struct: $state_thermo_isobaric_heat_rejection {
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

$stmac: ($name <- "ThermodynamicCycleStateMachine"; $model <- "finite-state-machines") {
    $states: [$struct:$state_thermo_reservoir_uninitialized, $struct:$state_thermo_isentropic_compression, $struct:$state_thermo_isobaric_heat_addition, $struct:$state_thermo_isentropic_expansion, $struct:$state_thermo_isobaric_heat_rejection, $struct:$state_thermo_equilibrium_converged, $struct:$state_thermo_second_law_violation];
    $init: $struct:$state_thermo_reservoir_uninitialized;
    # terminal states (no outgoing transition; events are named signals delivered with `trigger`): $state_thermo_equilibrium_converged, $state_thermo_second_law_violation

    $transition: (from: $state_thermo_reservoir_uninitialized, to: $state_thermo_isentropic_compression, on: induct_working_fluid_state_1);
    $transition: (from: $state_thermo_isentropic_compression, to: $state_thermo_isobaric_heat_addition, on: compress_state_1_to_2s);
    $transition: (from: $state_thermo_isobaric_heat_addition, to: $state_thermo_isentropic_expansion, on: combust_isobaric_state_2_to_3);
    $transition: (from: $state_thermo_isentropic_expansion, to: $state_thermo_isobaric_heat_rejection, on: expand_turbine_state_3_to_4s);
    $transition: (from: $state_thermo_isobaric_heat_rejection, to: $state_thermo_second_law_violation, on: clausius_inequality_violated);
    $transition: (from: $state_thermo_isobaric_heat_rejection, to: $state_thermo_equilibrium_converged, on: close_cycle_and_verify_exergy);
}

# vmem tier placement: $tier0_cache (decorator form removed; not defined by conventions, R2-D5-02)
$fn: "simulate_rankine_brayton_cycle"(float64 t_min_K, float64 t_max_K, float64 rp) -> Result[CyclePerformanceReport, ThermodynamicsError] {
    $if (t_min_K <= 0.0 || t_max_K <= t_min_K) {
        $ret Err(ThermodynamicsError::ERR_THERMO_NEGATIVE_ABSOLUTE_TEMPERATURE);
    }
    $ret PowerCycleAndEosSolver::brayton_cycle_analyze(t_min_K, t_max_K, rp, 0.88, 0.92);
}
```

Transition guards: `clausius_inequality_violated` fires when the computed $\sigma_{gen}=\oint \delta Q/T<0$ beyond a `1e-9` relative tolerance (numerical noise below that is clamped to 0). The machine holds only `float64` payloads: it is `COMPUTE` and re-entrant (each instance owns its state; no shared mutable state).

---

# 5. END-TO-END WORKED EXAMPLE (`.vtra`)

```vetra
$import: {
    ThermodynamicsAndHeat, PowerCycleAndEosSolver, StatisticalPartitionEngine
} $from "$std::science::thermodynamics";

$fn: "entry_thermodynamics_demo"() -> i32 {
    # 1. Gas-turbine Brayton cycle with pressure ratio 18:1 and T_max = 1650 K
    CyclePerformanceReport brayton <- PowerCycleAndEosSolver::brayton_cycle_analyze(300.0, 1650.0, 18.0, 0.89, 0.93).unwrap();

    # 2. Debye molar heat capacity of diamond (Theta_D = 2230 K) at room temperature
    #    Debye model gives C_V ~ 6 J/(mol K), well below the Dulong-Petit limit 3R = 24.94 J/(mol K).
    float64 cv_diamond <- StatisticalPartitionEngine::debye_heat_capacity_molar(298.15, 2230.0);

    # 3. 1D transient heat conduction over a 4-node rod. Stability: Fo = alpha*dt/dx^2 = 1.11e-4*0.1/1e-4 = 0.111 <= 0.5 (explicit scheme)
    $arr[float64] T_profile <- ThermodynamicsAndHeat::solve_heat_equation_1d([400.0, 350.0, 300.0, 300.0], 1.11e-4, 0.01, 0.1, 100).unwrap();
    $ret 0;
}
```

### 5.1 Realistic example: PR compressibility at supercritical CO2 and a Rankine cycle sweep

```vetra
$import: { PowerCycleAndEosSolver, FluidCriticalProps, SteamTableIapws97, ThermodynamicsError } $from "$std::science::thermodynamics";

$fn: "co2_density_and_rankine_sweep"() -> Result[$void, ThermodynamicsError] {
    # CO2: Tc = 304.1282 K, Pc = 7.3773 MPa, omega = 0.22394, M = 44.0095e-3 kg/mol
    FluidCriticalProps co2 <- FluidCriticalProps{ substance_name <- "CO2", tc_K <- 304.1282, pc_Pa <- 7.3773e6,
                                                  acentric_omega <- 0.22394, molar_mass_kg_mol <- 44.0095e-3 };
    # 320 K / 10 MPa lies above Tc and Pc: exactly one real root (no ambiguity between liquid and vapour)
    Arr[float64:3] z <- PowerCycleAndEosSolver::peng_robinson_compressibility_Z(320.0, 10.0e6, &co2);
    float64 rho_kg_m3 <- (10.0e6 * co2.molar_mass_kg_mol) / (z[0] * 8.314462618 * 320.0);   # z[0] = the real root; unused slots = NaN

    # Rankine sweep: boiler pressure 4..16 MPa, 823.15 K superheat, 10 kPa condenser
    float64 best_eta <- 0.0;
    $for: pb in [4.0e6, 8.0e6, 12.0e6, 16.0e6] {
        CyclePerformanceReport r <- PowerCycleAndEosSolver::rankine_cycle_analyze(pb, 823.15, 10.0e3, 0.85, 0.87)?;
        $if (r.thermal_efficiency_eta > best_eta) { best_eta <- r.thermal_efficiency_eta; }
    }
    # efficiency rises monotonically with boiler pressure in this range (about 0.33 .. 0.40 for the stated efficiencies)
    assert_true(best_eta > 0.30);
    $ret Ok(());
}
```

---

# 6. STEAM TABLES, HEAT EQUATION & REMAINING TYPES (`SteamTableIapws97`, `CombustionReactionSpec`, `ThermodynamicsAndHeat`)

## 6.1 IAPWS-IF97 region map

| Region | Domain | Basic equation | API |
| :--- | :--- | :--- | :--- |
| 1 | $273.15\,\text{K}\le T\le623.15\,\text{K}$, $P_s(T)\le P\le100$ MPa (compressed liquid) | Gibbs $g(P,T)$, 34 terms | `region_properties_pt` |
| 2 | $273.15\,\text{K}\le T\le1073.15\,\text{K}$, $P\le P_s(T)$ (T up to 623.15 K) / $P\le P_{B23}(T)$ above; up to 100 MPa | Gibbs, ideal + residual | `region_properties_pt` |
| 3 | $T$ between 623.15 K and the B23 line, up to 100 MPa (near-critical) | Helmholtz $f(\rho,T)$, 40 terms | `region_properties_pt` (iterates $\rho$ from $(P,T)$) |
| 4 | saturation line $273.15\,\text{K}\le T\le647.096\,\text{K}$ | $P_s(T)$ quadratic-form equation | `saturation_pressure_t`, `saturation_temperature_p` |
| 5 | $1073.15\,\text{K}\le T\le2273.15\,\text{K}$, $P\le50$ MPa | Gibbs, ideal + residual | `region_properties_pt` |

The B23 boundary is $P_{B23}(T)=n_1+n_2T+n_3T^2$ MPa (and its inverse $T_{B23}(P)$), with $T_{B23}(P=16.529\,\text{MPa})=623.15$ K. Critical point: $T_c=647.096$ K, $P_c=22.064$ MPa, $\rho_c=322$ kg/m³; triple point 273.16 K, 611.657 Pa. Inverse functions `T_ph`, `T_ps`, `h_ps`, `P_hs` (backward equations, region-wise sub-regions 3a-3t) are provided with documented IF97 maximum errors (a few mK); the forward/backward consistency test is in Section 9.5. Values are accurate to the IF97 tolerance (about 1e-5 relative; IF97 is *not* the more precise IAPWS-95, which is exposed as an option `Formulation::Iapws95` using the Helmholtz 56-term equation).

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
    $mtd: "temperature_ph"(float64 pressure_Pa, float64 enthalpy_h_J_kg) -> Result[float64, ThermodynamicsError];       # backward equation T(p,h)
    $mtd: "properties_ps"(float64 pressure_Pa, float64 entropy_s_J_kgK) -> Result[ThermoState, ThermodynamicsError];   # needed by isentropic turbine
    $mtd: "region_of"(float64 pressure_Pa, float64 temp_K) -> Result[u8, ThermodynamicsError];                        # returns 1,2,3,4,5
}

$cls: "ThermodynamicsAndHeat" {
    $mtd: "solve_heat_equation_1d"(&$arr[float64] u0_K, float64 alpha_m2_s, float64 dx_m, float64 dt_s, u32 steps) -> Result[$arr[float64], ThermodynamicsError];
    $mtd: "solve_heat_equation_1d_cn"(&$arr[float64] u0_K, float64 alpha_m2_s, float64 dx_m, float64 dt_s, u32 steps) -> Result[$arr[float64], ThermodynamicsError]; # Crank-Nicolson, unconditionally stable
    $mtd: "solve_heat_equation_1d_async"(&$arr[float64] u0_K, float64 alpha_m2_s, float64 dx_m, float64 dt_s, u32 steps) -> $handle[Result[$arr[float64], ThermodynamicsError]];
    $mtd: "fourier_conduction_flux"(float64 k_W_mK, &$arr[float64] grad_T) -> $arr[float64];
    $mtd: "wien_peak_wavelength_m"(float64 temp_K) -> Result[float64, ThermodynamicsError];
}
```

Boundary conditions of the heat solvers: Dirichlet at both ends (first and last element of `u0_K` are held fixed). The explicit scheme requires $Fo=\alpha\,\Delta t/\Delta x^2\le1/2$; violation returns `Err(ERR_THERMO_UNSTABLE_TIMESTEP)` instead of producing a diverging field. Crank–Nicolson solves a tridiagonal system per step (Thomas algorithm, $O(N)$, no pivoting needed because the matrix is diagonally dominant). Workspace is `2*N` `float64` in `$tier0_cache`; larger grids spill to `$tier2_dram`.

---

# 7. MIXTURES, FUGACITY, FLASH, CHEMICAL EQUILIBRIUM & NASA POLYNOMIALS (new; upstream: Cantera, CoolProp, `thermo`, `chemicals`)

## 7.1 Mixture EOS with one-fluid mixing rules

For component mole fractions $x_i$ and binary interaction parameters $k_{ij}$ (default 0): $a_m=\sum_i\sum_jx_ix_j\sqrt{a_ia_j}(1-k_{ij})$, $b_m=\sum_ix_ib_i$. The fugacity coefficient of component $i$ in a cubic EOS (PR form):
$$\ln\varphi_i=\frac{b_i}{b_m}(Z-1)-\ln(Z-B)-\frac{A}{2\sqrt2B}\Bigl(\frac{2\sum_jx_ja_{ij}}{a_m}-\frac{b_i}{b_m}\Bigr)\ln\frac{Z+(1+\sqrt2)B}{Z+(1-\sqrt2)B}$$
with $A=a_mP/R^2T^2$, $B=b_mP/RT$.

## 7.2 Isothermal flash (Rachford–Rice, successive substitution + Newton)

Given feed $z_i$, $T$, $P$: initial $K_i$ from Wilson, $K_i=\dfrac{P_{c,i}}{P}\exp\bigl[5.373(1+\omega_i)(1-T_{c,i}/T)\bigr]$; solve $\sum_i\dfrac{z_i(K_i-1)}{1+\beta(K_i-1)}=0$ for vapour fraction $\beta\in[\beta_{min},\beta_{max}]$ (Newton with bisection fallback, monotonic in $\beta$), update $K_i=\varphi_i^L/\varphi_i^V$, iterate until $\max|\ln K_i^{new}-\ln K_i^{old}|<10^{-10}$ (max 200 successive-substitution iterations, then switch to a second-order accelerated step). Trivial-solution check: if all $K_i\to1$ the result is `single_phase` and a Michelsen stability test (tangent-plane distance) decides stability. Non-convergence returns `ERR_THERMO_NONCONVERGENT_FLASH`.

## 7.3 Chemical equilibrium by Gibbs minimisation

Minimise $G=\sum_in_i\mu_i$ subject to element balances $\mathbf{A}\mathbf n=\mathbf b$ and $n_i\ge0$ (RAND/Lagrange-multiplier Newton in $\ln n_i$ with step damping; same algorithm class as Cantera `equilibrate('TP'|'HP'|'UV'|'SP')` and NASA CEA). Adiabatic flame temperature = `equilibrate_hp`: solves $H(T,\mathbf n)=H_{reactants}$ at constant $P$ nested with the species distribution. Rule-of-thumb check: stoichiometric methane–air at 1 atm, 298 K reactants gives $T_{ad}\approx2226$ K (equilibrium, dissociation included) versus about 2328 K for the frozen (complete-combustion) estimate.

## 7.4 NASA 7-coefficient polynomials

$c_p/R=a_1+a_2T+a_3T^2+a_4T^3+a_5T^4$; $H/RT=a_1+a_2T/2+a_3T^2/3+a_4T^3/4+a_5T^4/5+a_6/T$; $S/R=a_1\ln T+a_2T+a_3T^2/2+a_4T^3/3+a_5T^4/4+a_7$. Two temperature ranges per species (low $200$-$1000$ K, high $1000$-$6000$ K) joined at $T_{mid}$ (continuous in $c_p$, $H$, $S$ to $<10^{-6}$ relative). Data files in the NASA-7 `.nasa7` text format are read by the `$std::science::thermodynamics::species_db` loader (ASYNC `load`, since it reads a file; once loaded, evaluation is `COMPUTE`).

```vetra
$struct: SpeciesThermo {
    $string name;
    float64 t_low_K;
    float64 t_mid_K;
    float64 t_high_K;
    Arr[float64:7] coeffs_low;
    Arr[float64:7] coeffs_high;
    float64 molar_mass_kg_mol;
    $arr[$string] elements;                # element symbols
    $arr[i32] element_counts;
}

$struct: FlashResult {
    float64 vapour_fraction_beta;
    $arr[float64] x_liquid;
    $arr[float64] y_vapour;
    $arr[float64] k_values;
    u32 iterations;
    bool single_phase;
}

$cls: "MixtureThermo" {
    $mtd: "fugacity_coefficients"(EosKind kind, &$arr[float64] x, float64 T_K, float64 P_Pa, &$arr[FluidCriticalProps] fluids, &$arr[float64] kij_flat) -> Result[$arr[float64], ThermodynamicsError];
    $mtd: "flash_tp"(&$arr[float64] z_feed, float64 T_K, float64 P_Pa, &$arr[FluidCriticalProps] fluids, EosKind kind <- EosKind::PengRobinson) -> Result[FlashResult, ThermodynamicsError];
    $mtd: "flash_tp_async"(&$arr[float64] z_feed, float64 T_K, float64 P_Pa, &$arr[FluidCriticalProps] fluids, EosKind kind <- EosKind::PengRobinson) -> $handle[Result[FlashResult, ThermodynamicsError]];
    $mtd: "bubble_point_p"(&$arr[float64] x, float64 T_K, &$arr[FluidCriticalProps] fluids) -> Result[float64, ThermodynamicsError];
    $mtd: "dew_point_p"(&$arr[float64] y, float64 T_K, &$arr[FluidCriticalProps] fluids) -> Result[float64, ThermodynamicsError];
    $mtd: "antoine_vapor_pressure_Pa"(float64 T_K, float64 A, float64 B, float64 C) -> Result[float64, ThermodynamicsError]; # log10(P/Pa) = A - B/(C + T)
}

$cls: "ChemicalEquilibrium" {
    $mtd: "equilibrate_tp"(&$arr[SpeciesThermo] species, &$arr[float64] n0_mol, float64 T_K, float64 P_Pa) -> Result[$arr[float64], ThermodynamicsError];
    $mtd: "equilibrate_hp"(&$arr[SpeciesThermo] species, &$arr[float64] n0_mol, float64 H_target_J, float64 P_Pa) -> Result[(float64 T_K, $arr[float64] n_mol), ThermodynamicsError];
    $mtd: "adiabatic_flame_temperature"(&CombustionReactionSpec rxn, &$arr[SpeciesThermo] species, float64 T_reactants_K, float64 P_Pa) -> Result[float64, ThermodynamicsError];
    $mtd: "equilibrate_tp_async"(&$arr[SpeciesThermo] species, &$arr[float64] n0_mol, float64 T_K, float64 P_Pa) -> $handle[Result[$arr[float64], ThermodynamicsError]];
}

$cls: "NasaPolynomials" {
    $mtd: "cp_over_R"(&SpeciesThermo sp, float64 T_K) -> Result[float64, ThermodynamicsError];
    $mtd: "h_over_RT"(&SpeciesThermo sp, float64 T_K) -> Result[float64, ThermodynamicsError];
    $mtd: "s_over_R"(&SpeciesThermo sp, float64 T_K) -> Result[float64, ThermodynamicsError];
    $mtd: "gibbs_molar_J_mol"(&SpeciesThermo sp, float64 T_K) -> Result[float64, ThermodynamicsError];
}
```

Worked example (binary flash and a methane flame):

```vetra
$fn: "propane_butane_flash"() -> Result[FlashResult, ThermodynamicsError] {
    FluidCriticalProps c3 <- FluidCriticalProps{ substance_name <- "propane", tc_K <- 369.83, pc_Pa <- 4.248e6, acentric_omega <- 0.152, molar_mass_kg_mol <- 44.097e-3 };
    FluidCriticalProps c4 <- FluidCriticalProps{ substance_name <- "n-butane", tc_K <- 425.12, pc_Pa <- 3.796e6, acentric_omega <- 0.200, molar_mass_kg_mol <- 58.123e-3 };
    $arr[FluidCriticalProps] comps <- [c3, c4];
    $arr[float64] z <- [0.5, 0.5];
    # 350 K, 1.2 MPa lies between the bubble and dew pressures of the 50/50 mixture -> two-phase
    $ret MixtureThermo::flash_tp(&z, 350.0, 1.2e6, &comps, EosKind::PengRobinson);
}
```

---

# 8. HEAT TRANSFER CORRELATIONS, EXCHANGERS & RADIATION (new; upstream: `ht`, `fluids`, Incropera/Cengel correlations)

| Group | Relations | API |
| :--- | :--- | :--- |
| Dimensionless numbers | $Re=\rho uL/\mu$, $Pr=c_p\mu/k$, $Nu=hL/k$, $Bi=hL_c/k$, $Fo=\alpha t/L^2$, $Ra=g\beta\Delta TL^3/(\nu\alpha)$ | `reynolds`, `prandtl`, `nusselt`, `biot`, `fourier_number`, `rayleigh` |
| Internal forced convection | Dittus–Boelter $Nu=0.023Re^{0.8}Pr^n$ ($n=0.4$ heating, $0.3$ cooling; $Re>10^4$, $0.6<Pr<160$); Gnielinski $Nu=\dfrac{(f/8)(Re-1000)Pr}{1+12.7\sqrt{f/8}(Pr^{2/3}-1)}$ ($3000<Re<5\times10^6$); laminar fully-developed $Nu=3.66$ (const $T_w$), $4.36$ (const flux) | `nusselt_dittus_boelter`, `nusselt_gnielinski`, `nusselt_laminar_tube` |
| External flow | Churchill–Bernstein cylinder, Whitaker sphere, flat plate $Nu_x=0.332Re_x^{1/2}Pr^{1/3}$ (laminar) | `nusselt_cylinder_cb`, `nusselt_sphere_whitaker`, `nusselt_plate` |
| Natural convection | Churchill–Chu vertical plate $Nu=\Bigl\{0.825+\dfrac{0.387Ra^{1/6}}{[1+(0.492/Pr)^{9/16}]^{8/27}}\Bigr\}^2$ | `nusselt_natural_vertical_plate` |
| Lumped capacitance | $T(t)=T_\infty+(T_0-T_\infty)e^{-t/\tau}$, $\tau=\rho Vc_p/(hA)$, valid for $Bi<0.1$ | `lumped_cooling_temperature` |
| Heat exchangers | LMTD $\Delta T_{lm}=(\Delta T_1-\Delta T_2)/\ln(\Delta T_1/\Delta T_2)$ with $F$-correction; $\varepsilon$-NTU: counterflow $\varepsilon=\dfrac{1-e^{-NTU(1-C_r)}}{1-C_re^{-NTU(1-C_r)}}$ ($C_r<1$), parallel $\varepsilon=\dfrac{1-e^{-NTU(1+C_r)}}{1+C_r}$ | `lmtd`, `effectiveness_ntu`, `ntu_from_effectiveness` |
| Radiation | grey-body exchange $q_{12}=\sigma(T_1^4-T_2^4)/(\frac{1-\epsilon_1}{\epsilon_1A_1}+\frac{1}{A_1F_{12}}+\frac{1-\epsilon_2}{\epsilon_2A_2})$; view-factor reciprocity $A_iF_{ij}=A_jF_{ji}$, summation $\sum_jF_{ij}=1$ | `grey_body_exchange`, `view_factor_parallel_discs`, `radiosity_network_solve` |

Edge cases: LMTD with $\Delta T_1=\Delta T_2$ uses the limit $\Delta T_{lm}=\Delta T_1$ (no division by zero); $C_r=1$ counterflow uses $\varepsilon=NTU/(1+NTU)$; $Bi\ge0.1$ in `lumped_cooling_temperature` returns `Err(ERR_THERMO_OUT_OF_VALIDITY)` unless `allow_invalid <- true`.

```vetra
$cls: "HeatTransfer" {
    $mtd: "nusselt_gnielinski"(float64 Re, float64 Pr, float64 darcy_f) -> Result[float64, ThermodynamicsError];
    $mtd: "nusselt_dittus_boelter"(float64 Re, float64 Pr, bool heating) -> Result[float64, ThermodynamicsError];
    $mtd: "lumped_cooling_temperature"(float64 T0_K, float64 Tinf_K, float64 tau_s, float64 t_s, float64 biot, bool allow_invalid <- false) -> Result[float64, ThermodynamicsError];
    $mtd: "lmtd"(float64 dT1_K, float64 dT2_K) -> Result[float64, ThermodynamicsError];
    $mtd: "effectiveness_ntu"(float64 ntu, float64 c_ratio, bool counterflow) -> Result[float64, ThermodynamicsError];
    $mtd: "grey_body_exchange"(float64 T1_K, float64 T2_K, float64 eps1, float64 eps2, float64 A1_m2, float64 F12, float64 A2_m2) -> Result[float64, ThermodynamicsError];
}
```

---

# 9. ERROR MODEL, EXECUTION CLASSES, EDGE CASES, THREAD-SAFETY & TESTING

## 9.1 Error model and execution classes

```vetra
@error_band("E12540..E12559")
$enum: ThermodynamicsError : uint16 {
    ERR_THERMO_NEGATIVE_ABSOLUTE_TEMPERATURE = 12540,    # legacy: NegativeAbsoluteTemperature; T <= 0 K
    ERR_THERMO_SECOND_LAW_ENTROPY_DECREASE   = 12541,    # legacy: SecondLawEntropyDecrease
    ERR_THERMO_SUPERCRITICAL_PHASE_AMBIGUITY = 12542,    # legacy: SupercriticalPhaseAmbiguity; phase label requested above (Tc, Pc)
    ERR_THERMO_NONCONVERGENT_FLASH           = 12543,    # legacy: NonConvergentFlashCalculation
    ERR_THERMO_INVALID_PARAMETER             = 12544,    # non-finite, negative pressure/volume/mole count, bad mole fractions (sum != 1 +- 1e-9)
    ERR_THERMO_OUT_OF_RANGE_IF97             = 12545,    # (P,T) outside IF97 regions 1-5
    ERR_THERMO_NO_REAL_ROOT                  = 12546,    # cubic EOS has no physical (Z > B) root
    ERR_THERMO_UNSTABLE_TIMESTEP             = 12547,    # explicit scheme Fo > 1/2
    ERR_THERMO_UNKNOWN_SUBSTANCE             = 12548,    # species not in the loaded database
    ERR_THERMO_COMPOSITION_INVALID           = 12549,    # element balance infeasible / negative moles
    ERR_THERMO_NOT_IN_TWO_PHASE              = 12550,    # quality requested outside the dome
    ERR_THERMO_OUT_OF_VALIDITY               = 12551,    # correlation validity (Bi, Re, Pr) violated
    ERR_THERMO_NO_CONVERGENCE                = 12552,    # generic iterative solver (equilibrium, wet-bulb, Monte Carlo)
    ERR_THERMO_DIMENSION_MISMATCH            = 12553     # array length mismatch (levels vs degeneracies, species vs n0)
}
```

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `ThermodynamicsError` -> `@error_band("E12540..E12559")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8. The former bare variant names (`NegativeAbsoluteTemperature`, ...) are retired in favour of the `ERR_THERMO_*` spelling shown above (first four codes unchanged: E12540-E12543).

| API group | Execution class | Complexity | Memory / tier |
| :--- | :--- | :--- | :--- |
| EOS pressure, cycle closed forms, Carnot, Gibbs, radiation | `COMPUTE` | $O(1)$ | stack |
| Cubic roots `peng_robinson_compressibility_Z` | `COMPUTE` | $O(1)$ | stack |
| `SteamTableIapws97::*` (forward) | `COMPUTE` | $O(1)$ (about 40-100 flops) | coefficient tables `$tier2_dram` read-only, hot rows in `$tier0_cache` |
| `SteamTableIapws97::temperature_ph/properties_ps` (backward) | `COMPUTE` | $O(1)$ (regions 1,2) / bounded Newton (region 3) | as above |
| `solve_heat_equation_1d` | `COMPUTE` up to `N*steps <= 2^20`, else use `_async` | $O(N\cdot\text{steps})$ | `2N` float64 workspace |
| `*_async` variants (heat, flash, equilibrium, Ising) | `ASYNC` (`$handle[Result[...]]`) | as sync twin | chunked, yields to `$tc` every 64 sweeps / 256 iterations |
| `species_db::load` | `ASYNC` (file read) | $O(\text{file})$ | `$tier2_dram` |
| SYNC-GATE | none | - | the library never takes a SYNC-GATE |

## 9.2 Edge cases

| Condition / Operation | Behaviour / `ThermodynamicsError` | Notes |
| :--- | :--- | :--- |
| `T_K <= 0.0` in any EOS, Carnot, or statistical function | `Err(ThermodynamicsError::ERR_THERMO_NEGATIVE_ABSOLUTE_TEMPERATURE)` | Third Law / Kelvin scale boundary |
| `carnot_efficiency(T_cold, T_hot)` with `T_cold > T_hot` | `Err(ERR_THERMO_SECOND_LAW_ENTROPY_DECREASE)` (never clamped; resolves the earlier "clamped or Err" ambiguity) | Physical heat engine requires `0 < T_cold < T_hot`; `T_cold == T_hot` returns `Ok(0.0)` |
| `bose_einstein_occ(E, mu, T)` with `E <= mu` | Returns `+Inf` at `E == mu` (BEC onset); `E < mu` returns `NaN` | Boson chemical potential satisfies `mu <= E_ground` |
| `fermi_dirac_occ` with `(E-mu)/kT` > 700 or < -700 | saturates to 0.0 / 1.0 without overflow (uses $1/(1+e^x)$ with sign-split) | |
| `solve_eos_molar_volume` above $T_c$ | returns `(v, v)` (liquid == vapour root) | |
| `region_properties_pt` outside IF97 | `Err(ERR_THERMO_OUT_OF_RANGE_IF97)` | $P>100$ MPa (50 MPa region 5), $T<273.15$ K or $>2273.15$ K |
| `saturation_pressure_t` with `T > 647.096` or `< 273.16` | `Err(ERR_THERMO_OUT_OF_RANGE_IF97)` | |
| `two_phase_quality` with `h` outside $[h_f,h_g]$ | `Err(ERR_THERMO_NOT_IN_TWO_PHASE)` | |
| `NaN` input to any function | `Err(ERR_THERMO_INVALID_PARAMETER)` where a `Result` is returned; plain-`float64` functions propagate `NaN` | |
| `canonical_partition_Z` with empty or mismatched arrays | `Err`/`NaN` per signature: `canonical_partition_thermo` returns `NaN`s; `Result` APIs return `ERR_THERMO_DIMENSION_MISMATCH` | |

## 9.3 Thread-safety and ownership

`EquationOfState`, `GibbsHelmholtz`, `SteamTableIapws97`, `NasaPolynomials`, `HeatTransfer` and `PowerCycleAndEosSolver` are stateless & `$sync`-safe (read-only shared tables); 1D heat equation workspaces reside in `$vmem.$tier0_cache`. `MixtureThermo` and `ChemicalEquilibrium` allocate per-call scratch (`$tier1_vram` is never used; scratch is `$tier2_dram` above 64 KiB). `IsingMetropolis::run` owns its RNG (seeded from `seed`) and is deterministic: identical `IsingConfig` yields bitwise-identical results on x86-64 and ARM64 because all reductions use a fixed summation order (no FMA contraction reordering across targets: the Metropolis acceptance table `exp(-dE/kT)` is precomputed once per call).

## 9.4 Determinism and numerics

- IF97 evaluation uses Horner form with fixed coefficient order; results are bit-reproducible per target but may differ by 1 ulp between x86-64 FMA and ARM64 FMA builds when `$fast_math` is on; with the default strict profile both contract identically (`fma` used in the same places).
- `expm1`/`log1p` are used in Planck and Bose–Einstein forms (`1/(expm1(x))`) to avoid cancellation at small $x$; Planck radiance overflow guard: for $hc/\lambda k_BT>700$ the result is `0.0` exactly.

## 9.5 Testing and benchmarks

```vetra
$test: "science_thermo_carnot_and_gibbs_smoke" {
    assert_true(abs(EquationOfState::carnot_efficiency(300.0, 600.0).unwrap() - 0.5) < 1e-12);
    $var: float64 dg <- GibbsHelmholtz::delta_g(-10000.0, 300.0, -20.0);
    assert_true(abs(dg - (-4000.0)) < 1e-12);
    assert_true(simulate_rankine_brayton_cycle(-10.0, 500.0, 10.0).is_err());
}

$test: "science_thermo_if97_verification_point" {
    # IAPWS-IF97 verification: Region 1, T = 300 K, P = 3 MPa -> v = 0.100215168e-2 m^3/kg, h = 115.331273 kJ/kg
    ThermoState s <- SteamTableIapws97::region_properties_pt(3.0e6, 300.0).unwrap();
    assert_true(abs(s.volume_m3 - 0.100215168e-2) < 1e-11);
}

$test: "science_thermo_saturation_roundtrip" {
    float64 ps <- SteamTableIapws97::saturation_pressure_t(373.15).unwrap();       # about 101.418 kPa (IF97)
    float64 ts <- SteamTableIapws97::saturation_temperature_p(ps).unwrap();
    assert_true(abs(ts - 373.15) < 1e-7);
}

$test: "science_thermo_otto_diesel_limit" {
    # Diesel efficiency tends to Otto as the cutoff ratio tends to 1
    float64 eo <- PowerCycleAndEosSolver::otto_cycle_efficiency(10.0, 1.4);
    float64 ed <- PowerCycleAndEosSolver::diesel_cycle_efficiency(10.0, 1.000001, 1.4);
    assert_true(abs(eo - ed) < 1e-5);
}

$test: "science_thermo_heat_equation_stability_guard" {
    # Fo = 1e-4 * 1.0 / 1e-4 = 1 > 0.5 -> must refuse the explicit scheme
    assert_true(ThermodynamicsAndHeat::solve_heat_equation_1d([300.0, 300.0, 300.0], 1.0e-4, 0.01, 1.0, 10).is_err());
}

$bench: "if97_region1_property_eval"(iterations: 10_000_000, warmup: 100_000) {
    black_box(SteamTableIapws97::region_properties_pt(3.0e6, 300.0));
}

$bench: "pr_compressibility_cubic_roots"(iterations: 20_000_000, warmup: 100_000) {
    black_box(PowerCycleAndEosSolver::peng_robinson_compressibility_Z(320.0, 10.0e6, &co2_props));
}
```

## 9.6 Authoritative `$export` manifest

```vetra
$export: {
    EosKind, ThermoProcess, ThermoState, EquationOfState,
    GibbsHelmholtz, StatMechEngine, StatMechTables, IsingConfig, IsingResult, IsingMetropolis,
    ThermodynamicCycleType, EquationOfStateModel, FluidCriticalProps, CyclePerformanceReport,
    SteamTableIapws97, PsychrometricState, CombustionReactionSpec, StatisticalPartitionEngine,
    ThermodynamicsAndHeat, PowerCycleAndEosSolver, SpeciesThermo, FlashResult,
    MixtureThermo, ChemicalEquilibrium, NasaPolynomials, HeatTransfer,
    ThermodynamicsError, $state_thermo_reservoir_uninitialized, $state_thermo_isentropic_compression, $state_thermo_isobaric_heat_addition,
    $state_thermo_isentropic_expansion, $state_thermo_isobaric_heat_rejection, $state_thermo_equilibrium_converged, $state_thermo_second_law_violation,
    ThermodynamicCycleStateMachine, simulate_rankine_brayton_cycle
};
```

---

# 10. UPSTREAM PARITY TABLE AND MIGRATION

| Upstream (language / library) | Item | Vetra |
| :--- | :--- | :--- |
| Python `scipy.constants` | `R`, `k`, `N_A`, `sigma`, `Wien`, `convert_temperature` | Section 1.1 constants; `celsius_to_K` |
| Python CoolProp | `PropsSI('H','T',T,'P',P,'Water')` | `SteamTableIapws97::region_properties_pt` (water); other fluids via cubic EOS `solve_eos_*` (Helmholtz multiparameter EOS for non-water fluids: not provided) |
| Python `iapws` | `IAPWS97(T=,P=)`, `IAPWS95` | `SteamTableIapws97` and `Formulation::Iapws95` |
| Python Cantera | `Solution.equilibrate('HP')`, `adiabatic_flame_temperature` | `ChemicalEquilibrium::equilibrate_hp`, `adiabatic_flame_temperature`; reaction kinetics (`ReactorNet`, `Reaction` rates): see [`std-science-library.md`](std-science-library.md) for the kinetics scope - not provided here |
| Python `thermo`/`chemicals` | `PR`, `FlashVL`, `Antoine` | `EquationOfState`, `MixtureThermo::flash_tp`, `antoine_vapor_pressure_Pa` |
| Python `ht`/`fluids` | `Nu_conv_internal`, `LMTD`, `effectiveness_NTU` | Section 8 `HeatTransfer` |
| C++ Boost.Math/`<cmath>` | `std::expm1`, `log1p` for Planck | used internally (Section 9.4) |
| C++ `<numbers>` / `std::riemann_zeta` | $\zeta(3/2)$ for BEC | `$std::numerics::riemann_zeta`, used by `bec_critical_temperature` |
| Java Apache Commons Math | `ode`, `analysis.integration` | Debye integral uses `$std::advmath` Gauss-Legendre; heat PDE built in |
| Rust `uom`, `peroxide` | typed units | typed units: `$std::science::units` (see [`std-science-library.md`](std-science-library.md)); this library takes raw `float64` SI |
| Fortran NASA CEA / `thermo.inp` | NASA-7/9 polynomials | `NasaPolynomials` (NASA-9 not provided; convert to 7-coefficient form with the `nasa9_to_7` tool) |
| Not provided | Reaction kinetics, CFD, REFPROP-class multiparameter EOS for non-water fluids, GPU-batched property tables | out of scope (separate packages) |
