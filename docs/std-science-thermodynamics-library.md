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

$export: { EosKind, ThermoProcess, ThermoState, EquationOfState, GibbsHelmholtz, StatMechEngine };
```

