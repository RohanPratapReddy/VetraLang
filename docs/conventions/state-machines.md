# STATE MACHINES AND CONTINUOUS DYNAMIC SYSTEMS SPECIFICATION

- **NOTE**: This specification defines the syntax, operational semantics, transition matrices, continuous integration methods, and concurrency models for all 11 state machine models supported by Vetra. For saving, loading, and transferring live `$stmac` FSMs (`.vsm`), see [`std-model-format-and-serialization-library.md`](../std/ml-dl/std-model-format-and-serialization-library.md).
- **CRITICAL INVARIANT**: Across ALL 11 models, **every individual state MUST strictly be defined as an individual `$struct`**. There are no untyped or anonymous states.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.

---

# 1. CORE ARCHITECTURE & THE STATE STRUCT INVARIANT

## 1. The Fundamental Invariant: Every State as an Individual $struct
- In Vetra, state definitions are not abstract strings or integers; they are first-class, strictly-typed data structs (`$struct`).
- **Architectural Rationale**:
  1. **Deterministic Memory Footprint**: Each state struct has fixed, predictable byte alignment and cache line residency.
  2. **Encapsulated State Context**: Local timers, transition counters, diagnostic payload data, error registers, and output pins reside directly inside the state struct.
  3. **Zero Ambiguity in Transitions**: Transition functions pass typed state structs, guaranteeing compile-time verification of valid state transitions.
  4. **State Machine Serialization**: A running state machine can be checkpointed, migrated across NUMA nodes or network streams, and restored by simply serializing its active state struct.

## 2. Syntax for Defining a State Machine ($stmac)
- The `$stmac` keyword defines a state machine instance.
- Syntax:
```vetra
$stmac: ($name <- "{StateMachine_Name}"; $model <- {model_type}){
    $states: [$struct:{State1}, $struct:{State2}, ...];
    $init: $struct:{InitialState};
    $transition: (from: {SourceState}, to: {TargetState}, on: {event}, if: {guard});
}
```

## 3. Transition Declarations & Transition Matrices ($transition / $matrix)
- **Edge Transition Syntax**:
  - `from`: Origin state struct type.
  - `to`: Destination state struct type.
  - `on`: Trigger event (`clock`, `trigger`, `reset`, or named signal).
  - `if`: Guard condition (boolean expression, threshold comparison, or `$cl` container evaluation).
  - `out`: Output action or emission payload.
- **Transition Matrix Representation ($matrix)**:
  - For high-density state machines, transitions can be declared as a 2D adjacency matrix table of transition rules.

## 4. Execution Controls (start, pause, restart, hlt, clock, trigger, reset)
- `start <sm>`: Initializes and enables the state machine in its `$init` state struct.
- `clock <sm>`: Advances the state machine by one synchronous clock step.
- `trigger <sm>`: Evaluates event-driven transitions immediately.
- `pause <sm>`: Halts state advancement while preserving the active state struct and counters.
- `restart <sm>`: Clears state history and resets to `$init` state struct.
- `hlt <sm>`: Disables the state machine and releases allocated resources.
- `reset <sm>`: Triggers hardware or software reset edge transition to the default reset state.

## 5. Reading and Inspecting State ($state, history, telemetry)
- `<sm>.$state`: Returns a reference to the currently active state `$struct`.
- Direct field reading: `<sm>.$state.field_name`.
- Telemetry: `<sm>.$telemetry` (transition count, time-in-state, last transition timestamp).

---

# 2. DISCRETE & CLASSICAL FINITE AUTOMATA MODELS

## 1. General Finite State Machine (finite-state-machines)
- Formal discrete sequential controller.

```vetra
# Every state is defined as an individual $struct
$struct: $name <- "FsmOffState"{
    int32 id <- 0;
    str status <- "POWER_OFF";
    bool power_rail_en <- false;
}

$struct: $name <- "FsmBootState"{
    int32 id <- 1;
    str status <- "BOOTING";
    int32 boot_progress <- 0;
    float32 voltage <- 3.3;
}

$struct: $name <- "FsmReadyState"{
    int32 id <- 2;
    str status <- "READY";
    int64 uptime_ticks <- 0;
}

$stmac: ($name <- "power_sequencer"; $model <- finite-state-machines){
    $states: [$struct:FsmOffState, $struct:FsmBootState, $struct:FsmReadyState];
    $init: $struct:FsmOffState;

    $transition: (from: FsmOffState, to: FsmBootState, on: trigger, if: pwr_switch === true);
    $transition: (from: FsmBootState, to: FsmReadyState, on: clock, if: boot_progress >= 100);
    $transition: (from: FsmReadyState, to: FsmOffState, on: trigger, if: pwr_switch === false);
}
```

## 2. Finite State Automaton (finite-state-automaton / DFA & NFA)
- Symbol recognition engine for formal languages, protocol handshakes, and packet verification.
- Accept states are explicitly designated by embedding `bool is_accept <- true;` inside the state struct.

```vetra
# Deterministic Finite Automaton (DFA) recognizing binary sequence "101"
$struct: $name <- "DfaStartState"{
    int32 id <- 0;
    bool is_accept <- false;
}

$struct: $name <- "DfaSaw1State"{
    int32 id <- 1;
    bool is_accept <- false;
}

$struct: $name <- "DfaSaw10State"{
    int32 id <- 2;
    bool is_accept <- false;
}

$struct: $name <- "DfaAcceptState"{
    int32 id <- 3;
    bool is_accept <- true;        # String accepted
}

$stmac: ($name <- "binary_pattern_dfa"; $model <- finite-state-automaton){
    $states: [$struct:DfaStartState, $struct:DfaSaw1State, $struct:DfaSaw10State, $struct:DfaAcceptState];
    $init: $struct:DfaStartState;

    # Transitions over alphabet {0, 1}
    $transition: (from: DfaStartState, to: DfaSaw1State, on: clock, if: symbol === 1);
    $transition: (from: DfaStartState, to: DfaStartState, on: clock, if: symbol === 0);

    $transition: (from: DfaSaw1State, to: DfaSaw10State, on: clock, if: symbol === 0);
    $transition: (from: DfaSaw1State, to: DfaSaw1State, on: clock, if: symbol === 1);

    $transition: (from: DfaSaw10State, to: DfaAcceptState, on: clock, if: symbol === 1);
    $transition: (from: DfaSaw10State, to: DfaStartState, on: clock, if: symbol === 0);

    $transition: (from: DfaAcceptState, to: DfaSaw1State, on: clock, if: symbol === 1);
    $transition: (from: DfaAcceptState, to: DfaSaw10State, on: clock, if: symbol === 0);
}
```

## 3. Mealy Machine (mealy-machine)
- Output is determined dynamically by **both the current state struct AND current input**: $output = \lambda(S_t, I_t)$.
- The transition declaration defines the generated `out:` action.

```vetra
$struct: $name <- "MealyIdle"{ int32 id <- 0; }
$struct: $name <- "MealyActive"{ int32 id <- 1; }

$stmac: ($name <- "edge_detector"; $model <- mealy-machine){
    $states: [$struct:MealyIdle, $struct:MealyActive];
    $init: $struct:MealyIdle;

    # Output produced during transition edge evaluation
    $transition: (from: MealyIdle, to: MealyActive, on: clock, if: pin === 1, out: emit_pulse(0x01));
    $transition: (from: MealyActive, to: MealyActive, on: clock, if: pin === 1, out: emit_level(0x00));
    $transition: (from: MealyActive, to: MealyIdle, on: clock, if: pin === 0, out: emit_pulse(0xFF));
    $transition: (from: MealyIdle, to: MealyIdle, on: clock, if: pin === 0, out: emit_level(0x00));
}
```

## 4. Moore Machine (moore-machine)
- Output is determined **solely by the active state struct**: $output = \lambda(S_t)$.
- Output values and signals are declared as explicit fields inside each state's `$struct`. When the machine enters a state struct, the output fields are emitted synchronously.

```vetra
$struct: $name <- "MooreGreen"{
    int32 id <- 0;
    int32 light_code <- 0b001;     # Green light output pin
    int32 duration_sec <- 30;
}

$struct: $name <- "MooreYellow"{
    int32 id <- 1;
    int32 light_code <- 0b010;     # Yellow light output pin
    int32 duration_sec <- 5;
}

$struct: $name <- "MooreRed"{
    int32 id <- 2;
    int32 light_code <- 0b100;     # Red light output pin
    int32 duration_sec <- 25;
}

$stmac: ($name <- "traffic_controller_sm"; $model <- moore-machine){
    $states: [$struct:MooreGreen, $struct:MooreYellow, $struct:MooreRed];
    $init: $struct:MooreGreen;

    $transition: (from: MooreGreen, to: MooreYellow, on: clock, if: timer >= MooreGreen.duration_sec);
    $transition: (from: MooreYellow, to: MooreRed, on: clock, if: timer >= MooreYellow.duration_sec);
    $transition: (from: MooreRed, to: MooreGreen, on: clock, if: timer >= MooreRed.duration_sec);
}
```

## 5. Regular Expressions Automata (regular-expressions)
- Character-class matching, quantifiers, and pattern recognition implemented via compiled state structs without backtracking.

```vetra
$struct: $name <- "RegexInitState"{ int32 id <- 0; bool is_accept <- false; }
$struct: $name <- "RegexWordCharState"{ int32 id <- 1; bool is_accept <- false; char8 matched; }
$struct: $name <- "RegexDigitState"{ int32 id <- 2; bool is_accept <- true; int32 digit_val; }

$stmac: ($name <- "ident_regex_fsa"; $model <- regular-expressions){
    $states: [$struct:RegexInitState, $struct:RegexWordCharState, $struct:RegexDigitState];
    $init: $struct:RegexInitState;

    # Pattern: [a-zA-Z_][0-9]*
    $transition: (from: RegexInitState, to: RegexWordCharState, on: clock, if: is_alpha(char) || char === '_');
    $transition: (from: RegexWordCharState, to: RegexWordCharState, on: clock, if: is_alpha(char));
    $transition: (from: RegexWordCharState, to: RegexDigitState, on: clock, if: is_digit(char));
    $transition: (from: RegexDigitState, to: RegexDigitState, on: clock, if: is_digit(char));
}
```

---

# 3. STOCHASTIC & PROBABILISTIC STATE SYSTEMS

## 1. Markov Chain (markov-chain)
- A memoryless stochastic model where the probability of transitioning to state $S_{t+1}$ depends solely on current state $S_t$:
  $$P(S_{t+1} = j \mid S_t = i) = P_{ij}$$
- Every state struct defines a transition probability distribution vector whose components sum to $1.0$.

```vetra
$struct: $name <- "MarketBullState"{
    int32 id <- 0;
    str regime <- "BULL";
    float32 prob_to_bull <- 0.80;
    float32 prob_to_bear <- 0.15;
    float32 prob_to_sideways <- 0.05;
}

$struct: $name <- "MarketBearState"{
    int32 id <- 1;
    str regime <- "BEAR";
    float32 prob_to_bull <- 0.20;
    float32 prob_to_bear <- 0.70;
    float32 prob_to_sideways <- 0.10;
}

$struct: $name <- "MarketSidewaysState"{
    int32 id <- 2;
    str regime <- "SIDEWAYS";
    float32 prob_to_bull <- 0.35;
    float32 prob_to_bear <- 0.35;
    float32 prob_to_sideways <- 0.30;
}

$stmac: ($name <- "regime_markov_chain"; $model <- markov-chain){
    $states: [$struct:MarketBullState, $struct:MarketBearState, $struct:MarketSidewaysState];
    $init: $struct:MarketBullState;

    # Stochastic transitions with probability weights
    $transition: (from: MarketBullState, to: MarketBullState, on: clock, prob: MarketBullState.prob_to_bull);
    $transition: (from: MarketBullState, to: MarketBearState, on: clock, prob: MarketBullState.prob_to_bear);
    $transition: (from: MarketBullState, to: MarketSidewaysState, on: clock, prob: MarketBullState.prob_to_sideways);

    $transition: (from: MarketBearState, to: MarketBullState, on: clock, prob: MarketBearState.prob_to_bull);
    $transition: (from: MarketBearState, to: MarketBearState, on: clock, prob: MarketBearState.prob_to_bear);
    $transition: (from: MarketBearState, to: MarketSidewaysState, on: clock, prob: MarketBearState.prob_to_sideways);

    $transition: (from: MarketSidewaysState, to: MarketBullState, on: clock, prob: MarketSidewaysState.prob_to_bull);
    $transition: (from: MarketSidewaysState, to: MarketBearState, on: clock, prob: MarketSidewaysState.prob_to_bear);
    $transition: (from: MarketSidewaysState, to: MarketSidewaysState, on: clock, prob: MarketSidewaysState.prob_to_sideways);
}
```

## 2. Transition Probability Matrix ($matrix)
- Direct declaration of transition probability matrices where each row sums to $1.0$:

```vetra
$matrix: ($name <- "markov_transition_matrix"; $dim <- [3, 3]){
    [0.80, 0.15, 0.05],
    [0.20, 0.70, 0.10],
    [0.35, 0.35, 0.30]
}
```

---

# 4. CONTINUOUS & HYBRID STATE SYSTEMS

- **NOTE**: Full linear state-space canonical realizations (`CCF`/`OCF`/`Modal`/Balanced Truncation), exact `Padé` discretization, LQR/Riccati synthesis, and non-linear state-space **localization/linearization methods** (Equilibrium Trim + Taylor Jacobian, Gain-Scheduled LPV Mesh, Lie-Derivative Feedback Linearization, `EKF`/`UKF`, Describing Functions) are provided natively by [`$std::signals`](../std/math/std-signals-library.md) (`$std::signals::statespace` & `$std::signals::linearize`), backed by stiff/symplectic ODE, DAE, and PDE solvers in [`$std::advmath`](../std/math/std-advanced-math-library.md) (`$std::advmath::diff_eq` & `$std::advmath::fields`).

## 1. Non-Finite Continuous Linear State Systems (non-finite continuous linear state systems)
- Systems governed by continuous linear state-space differential equations:
  $$\dot{x}(t) = A x(t) + B u(t)$$
  $$y(t) = C x(t) + D u(t)$$
- State coordinate vectors, velocities, inputs, and integration step sizes ($\Delta t$) reside inside the state struct.

```vetra
$struct: $name <- "LinearMotionState"{
    Arr[float64:3] position <- [0.0, 0.0, 0.0];      # State vector x
    Arr[float64:3] velocity <- [10.0, 0.0, 0.0];     # Velocity dx/dt
    Arr[float64:3] acceleration <- [0.0, -9.81, 0.0]; # Input vector u
    float64 dt <- 0.001;                              # Simulation time step delta
}

$stmac: ($name <- "ballistic_linear_system"; $model <- non-finite continuous linear state systems){
    $states: [$struct:LinearMotionState];
    $init: $struct:LinearMotionState;

    # Continuous integration step evaluated per clock tick
    $transition: (
        from: LinearMotionState,
        to: LinearMotionState,
        on: clock,
        eval: {
            # Euler integration step
            LinearMotionState.velocity += LinearMotionState.acceleration * LinearMotionState.dt;
            LinearMotionState.position += LinearMotionState.velocity * LinearMotionState.dt;
        }
    );
}
```

## 2. Non-Finite Continuous Non-Linear State Systems (non-finite continuous non-linear state systems)
- Continuous state space governed by non-linear dynamics:
  $$\dot{x}(t) = f(x(t), u(t))$$
- Principle of superposition does not apply; models limit-cycle oscillators, non-linear aerodynamics, and reaction-diffusion kinetics.

```vetra
# Van der Pol non-linear relaxation oscillator
$struct: $name <- "VanDerPolState"{
    float64 x <- 1.0;
    float64 y <- 0.0;             # dy/dt
    float64 mu <- 2.5;            # non-linear damping coefficient
    float64 dt <- 0.0005;
}

$stmac: ($name <- "vanderpol_oscillator"; $model <- non-finite continuous non-linear state systems){
    $states: [$struct:VanDerPolState];
    $init: $struct:VanDerPolState;

    $transition: (
        from: VanDerPolState,
        to: VanDerPolState,
        on: clock,
        eval: {
            # Runge-Kutta step for non-linear oscillator: d2x/dt2 - mu(1 - x^2)dx/dt + x = 0
            float64 dx = VanDerPolState.y;
            float64 dy = VanDerPolState.mu * (1.0 - (VanDerPolState.x ** 2)) * VanDerPolState.y - VanDerPolState.x;
            VanDerPolState.x += dx * VanDerPolState.dt;
            VanDerPolState.y += dy * VanDerPolState.dt;
        }
    );
}
```

---

# 5. SPATIAL, FLUID & APPROXIMATED STATE SYSTEMS

## 1. Continuously Approximated Non-Finite State Systems (continuously approximated non finite state systems)
- Large or infinite discrete state populations (such as packet queues, chemical molecules, or distributed agents) approximated using continuous fluid limit equations and mean-field dynamics.

```vetra
$struct: $name <- "FluidQueueState"{
    float64 fluid_level <- 50000.0;    # continuous approximation of discrete packets
    float64 inflow_rate <- 12000.0;    # packets/sec fluid drift
    float64 service_capacity <- 15000.0;
    float64 dt <- 0.01;
}

$stmac: ($name <- "queue_fluid_approximator"; $model <- continuously approximated non finite state systems){
    $states: [$struct:FluidQueueState];
    $init: $struct:FluidQueueState;

    $transition: (
        from: FluidQueueState,
        to: FluidQueueState,
        on: clock,
        eval: {
            float64 net_rate = FluidQueueState.inflow_rate - FluidQueueState.service_capacity;
            FluidQueueState.fluid_level = max(0.0, FluidQueueState.fluid_level + (net_rate * FluidQueueState.dt));
        }
    );
}
```

## 2. Local Space-Time Approximated Non-Finite State Systems (local space-time approximated non finite state systems)
- Solves continuous physical fields across spatial coordinates and temporal intervals by breaking dimensions down into localized finite-element mesh grid cell structs.

```vetra
# Spatial mesh cell struct in 2D thermal conduction grid
$struct: $name <- "ThermalGridCell"{
    int32 grid_x;
    int32 grid_y;
    float64 temperature;
    float64 thermal_conductivity;
    Arr[float64:4] neighbor_temps;    # [North, South, East, West]
    float64 dt <- 0.001;
}

$stmac: ($name <- "heat_diffusion_mesh"; $model <- local space-time approximated non finite state systems){
    $states: [$struct:ThermalGridCell];
    $init: $struct:ThermalGridCell;

    $transition: (
        from: ThermalGridCell,
        to: ThermalGridCell,
        on: clock,
        eval: {
            # 2D discrete Laplacian finite-difference operator
            float64 laplacian = (neighbor_temps[0] + neighbor_temps[1] + neighbor_temps[2] + neighbor_temps[3]) - (4.0 * temperature);
            temperature += thermal_conductivity * laplacian * dt;
        }
    );
}
```

---

# 6. NON-LINEAR CHAOTIC STATE SYSTEMS

## 1. Chaotic Dynamics & Sensitivity to Initial Conditions
- Deterministic, non-linear dynamical systems characterized by positive Lyapunov exponents, strange attractors, and extreme sensitivity to initial conditions (the butterfly effect).
- Requires double/quad precision (`float64` / `float128`) inside state structs to track sensitive state trajectories.

## 2. Lorenz Strange Attractor State Machine
- Classic chaotic system:
  $$\dot{x} = \sigma (y - x)$$
  $$\dot{y} = x (\rho - z) - y$$
  $$\dot{z} = x y - \beta z$$

```vetra
$struct: $name <- "LorenzChaoticState"{
    float64 x <- 0.1;
    float64 y <- 0.0;
    float64 z <- 0.0;
    float64 sigma <- 10.0;            # Prandtl number
    float64 rho <- 28.0;              # Rayleigh number
    float64 beta <- 2.6666667;        # Geometric factor (8/3)
    float64 dt <- 0.002;
    int64 step_count <- 0;
}

$stmac: ($name <- "lorenz_attractor"; $model <- non-linear chaotic state systems){
    $states: [$struct:LorenzChaoticState];
    $init: $struct:LorenzChaoticState;

    $transition: (
        from: LorenzChaoticState,
        to: LorenzChaoticState,
        on: clock,
        eval: {
            # Classical Lorenz equations
            float64 dx = LorenzChaoticState.sigma * (LorenzChaoticState.y - LorenzChaoticState.x);
            float64 dy = LorenzChaoticState.x * (LorenzChaoticState.rho - LorenzChaoticState.z) - LorenzChaoticState.y;
            float64 dz = (LorenzChaoticState.x * LorenzChaoticState.y) - (LorenzChaoticState.beta * LorenzChaoticState.z);

            LorenzChaoticState.x += dx * LorenzChaoticState.dt;
            LorenzChaoticState.y += dy * LorenzChaoticState.dt;
            LorenzChaoticState.z += dz * LorenzChaoticState.dt;
            LorenzChaoticState.step_count++;
        }
    );
}
```

## 3. Lyapunov Exponent Drift Detection & Divergence Control
- Using exponential divergence operators (`>>>`) to monitor trajectory divergence between perturbed state instances:

```vetra
if (abs(orbit_a.$state.x - orbit_b.$state.x) >>> divergence_threshold){
    # Exponential divergence detected (positive Lyapunov drift)
    trigger re_synchronize_orbits;
}
```

---

# 7. STATE MACHINE MODIFICATION & METAPROGRAMMING

- **NOTE**: use `$` only when building state machine for the first time and `@` for modifying it.

## 1. Adding States and Transitions (@stmac.add)
```vetra
# Define new state struct
$struct: $name <- "MaintenanceState"{
    int32 id <- 5;
    str status <- "MAINTENANCE";
}

# Add state struct to state machine in-flight
@stmac: "power_sequencer".add{
    $state: $struct:MaintenanceState;
    $transition: (from: FsmReadyState, to: MaintenanceState, on: trigger, if: maint_flag === true);
    $transition: (from: MaintenanceState, to: FsmReadyState, on: trigger, if: maint_flag === false);
}
```

## 2. Modifying Transitions and Actions (@stmac.chg)
```vetra
@stmac: "power_sequencer".chg{
    $transition: (from: FsmBootState, to: FsmReadyState, on: clock, if: boot_progress >= 90);
}
```

## 3. Removing States and Transitions (@stmac.rm)
```vetra
@stmac: "power_sequencer".rm{
    $state: $struct:MaintenanceState;
}
```

## 4. Overloading State Machines ($overload)
```vetra
$overload <- "0.0.1"   # or $override:$name <- "0.0.1"
@stmac: "power_sequencer"{
    $init: $struct:FsmBootState;
}
```

## 5. Namespacing State Machines (@namespace)
```vetra
@namespace: "{NameSpace_Name}"
$overload <- "0.0.1"
@stmac: "power_sequencer"{
    $init: $struct:FsmBootState;
}
```

---

# 8. HARDWARE, PIPELINE & BULK CONCURRENCY INTEGRATION

## 1. State Machine Integration within Pipelines ($pl)
- State machines can drive or filter stages within execution pipelines:

```vetra
$pl: ($name <- "controller_pipeline"; $threading <- SIME){
    $pu: {$type: "cpu"; $cores: 4;};
    $stmac: "power_sequencer";

    $stage: 1 <- $routine:"monitor_stage"(raw_signals){
        clock power_sequencer;
        current_state = power_sequencer.$state;
        ret (raw_signals, current_state);
    };
}
```

## 2. Driving Traffic Controllers ($tc) from State Structs
- State machine outputs directly govern queue priority and backpressure in traffic controllers:

```vetra
$tc: "mesh_tc";
if (power_sequencer.$state.status === "FAULT"){
    mesh_tc.throttle_all();
}
```

## 3. SIME Vectorized Multi-Instance State Machines (GPU Data-Parallel)
- Executes 4096 independent state machine instances in parallel across vector lanes:

```vetra
$bulk: ($name <- "parallel_fsm_grid"; $model <- SIME){
    $pu: {$type: "gpu"; $cores: 4096; $threads: 4096;};

    # 4096 independent state structs in vector array
    Arr[$struct:FsmReadyState:4096] agent_states;

    $kernel: $fn:"step_agents"(Arr[$struct:FsmReadyState:4096] states, Arr[int32:4096] inputs){
        # Parallel clock tick across all 4096 state machine instances
        clock states;
        ret states;
    }
}
```

## 4. MISE Triple-Redundant Fault-Tolerant Lockstep State Machines
- High-reliability aerospace systems running 3 redundant state machines with voting consensus:

```vetra
$bulk: ($name <- "mise_fsm_lockstep"; $model <- MISE){
    $pu: {$type: "cpu"; $cores: 3; $threads: 3;};

    $stmac: "sm_core_1";
    $stmac: "sm_core_2";
    $stmac: "sm_core_3";

    $vote: (mode: majority_exact){
        if ($consensus){
            commit_state($consensus_value);
        } else {
            intr(0xFA);              # voting disparity interrupt
            hlt;
        }
    }
}
```

## 5. MIME Distributed Multi-Handle State Machines
- Massively distributed state machines spanning heterogeneous processing handles:

```vetra
$bulk: ($name <- "mime_distributed_fsm"; $model <- MIME){
    $pu: {
        $type: "gpu";
        $cores: 2048;
        $handles: ["h_sensor_fsm", "h_actuator_fsm"];
    };

    $handle: "h_sensor_fsm" <- $async $fn:"sensor_loop"(){
        while (true){
            clock sensor_state_machine;
            ack "h_sensor_fsm";
        }
    };

    $handle: "h_actuator_fsm" <- $async $fn:"actuator_loop"(){
        while (true){
            trigger actuator_state_machine;
            ack "h_actuator_fsm";
        }
    };
}
```

---

# 6. MULTI-SCALE ROUTINE SCHEDULER, MICROPROCESSOR PIPELINE & TRAFFIC CONTROLLER FSMs

Following the universal **State Struct Invariant** (every individual state MUST strictly be declared as an individual `$struct: $state_...`), the runtime defines three canonical state machines governing Go-style routine scheduling, microprocessor-style stage execution, and `$tc` worker dispatch.

## 1. Multi-Scale Routine Scheduler State Machine (`routine_scheduler_fsm`)
```vetra
$struct: $state_rtn_created             { $id: 0; $name: "CREATED";             $tier: uint8; }
$struct: $state_rtn_queued_local        { $id: 1; $name: "QUEUED_LOCAL";        $dq_slot: uint32; }
$struct: $state_rtn_stolen_global       { $id: 2; $name: "STOLEN_GLOBAL";       $thief_id: uint16; }
$struct: $state_rtn_running_hyperthread { $id: 3; $name: "RUNNING_HYPERTHREAD"; $smt_id: uint16; }
$struct: $state_rtn_chan_blocked        { $id: 4; $name: "CHAN_BLOCKED";        $chan_ptr: uint64; }
$struct: $state_rtn_preempted           { $id: 5; $name: "PREEMPTED";           $quantum_ns: uint32; }
$struct: $state_rtn_completed           { $id: 6; $name: "COMPLETED";           $exit_code: int32; }

$stmac: ($name <- "routine_scheduler_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_rtn_created;

    $transition: ($from <- &$state_rtn_created, $to <- &$state_rtn_queued_local, $guard <- (spawned == true)) {
        $current_state <- &$state_rtn_queued_local;
    }
    $transition: ($from <- &$state_rtn_queued_local, $to <- &$state_rtn_stolen_global, $guard <- (thief_steal_ok == true)) {
        $current_state <- &$state_rtn_stolen_global;
    }
    $transition: ($from <- &$state_rtn_queued_local, $to <- &$state_rtn_running_hyperthread, $guard <- (worker_dispatched == true)) {
        $current_state <- &$state_rtn_running_hyperthread;
    }
    $transition: ($from <- &$state_rtn_stolen_global, $to <- &$state_rtn_running_hyperthread, $guard <- (worker_dispatched == true)) {
        $current_state <- &$state_rtn_running_hyperthread;
    }
    $transition: ($from <- &$state_rtn_running_hyperthread, $to <- &$state_rtn_chan_blocked, $guard <- (chan_wait == true)) {
        $current_state <- &$state_rtn_chan_blocked;
    }
    $transition: ($from <- &$state_rtn_chan_blocked, $to <- &$state_rtn_queued_local, $guard <- (chan_ready == true)) {
        $current_state <- &$state_rtn_queued_local;
    }
    $transition: ($from <- &$state_rtn_running_hyperthread, $to <- &$state_rtn_preempted, $guard <- (tc_preempt == true)) {
        $current_state <- &$state_rtn_preempted;
    }
    $transition: ($from <- &$state_rtn_preempted, $to <- &$state_rtn_queued_local, $guard <- (requeued == true)) {
        $current_state <- &$state_rtn_queued_local;
    }
    $transition: ($from <- &$state_rtn_running_hyperthread, $to <- &$state_rtn_completed, $guard <- (returned == true)) {
        $current_state <- &$state_rtn_completed;
    }
}
```

## 2. Microprocessor Pipeline Stage State Machine (`microprocessor_pipeline_fsm`)
```vetra
$struct: $state_pipe_idle           { $id: 0; $name: "IDLE";           }
$struct: $state_pipe_fetch          { $id: 1; $name: "FETCH_IF";       $pc: uint64; }
$struct: $state_pipe_decode         { $id: 2; $name: "DECODE_ID";      $opcode: uint32; }
$struct: $state_pipe_issue          { $id: 3; $name: "ISSUE_RS";       $rob_idx: uint16; }
$struct: $state_pipe_execute        { $id: 4; $name: "EXECUTE_EX";     $lane_mask: uint32; }
$struct: $state_pipe_hazard_stall   { $id: 5; $name: "HAZARD_STALL";   $stall_cycles: uint16; }
$struct: $state_pipe_forward_bypass { $id: 6; $name: "FORWARD_BYPASS"; $bypass_val: uint64; }
$struct: $state_pipe_writeback      { $id: 7; $name: "WRITEBACK_WB";   }
$struct: $state_pipe_commit_retired { $id: 8; $name: "COMMIT_RETIRED"; }
$struct: $state_pipe_flushed        { $id: 9; $name: "FLUSHED";        }

$stmac: ($name <- "microprocessor_pipeline_fsm"; $model <- "synchronous-fsm") {
    $current_state: &$state_pipe_idle;

    $transition: ($from <- &$state_pipe_idle, $to <- &$state_pipe_fetch, $guard <- (clock_tick == true)) {
        $current_state <- &$state_pipe_fetch;
    }
    $transition: ($from <- &$state_pipe_fetch, $to <- &$state_pipe_decode, $guard <- (icache_hit == true)) {
        $current_state <- &$state_pipe_decode;
    }
    $transition: ($from <- &$state_pipe_decode, $to <- &$state_pipe_issue, $guard <- (rob_space_ok == true)) {
        $current_state <- &$state_pipe_issue;
    }
    $transition: ($from <- &$state_pipe_issue, $to <- &$state_pipe_hazard_stall, $guard <- (raw_stall == true && !forward_ok)) {
        $current_state <- &$state_pipe_hazard_stall;
    }
    $transition: ($from <- &$state_pipe_issue, $to <- &$state_pipe_forward_bypass, $guard <- (raw_stall == true && forward_ok == true)) {
        $current_state <- &$state_pipe_forward_bypass;
    }
    $transition: ($from <- &$state_pipe_hazard_stall, $to <- &$state_pipe_execute, $guard <- (hazard_cleared == true)) {
        $current_state <- &$state_pipe_execute;
    }
    $transition: ($from <- &$state_pipe_forward_bypass, $to <- &$state_pipe_execute, $guard <- (operands_latched == true)) {
        $current_state <- &$state_pipe_execute;
    }
    $transition: ($from <- &$state_pipe_issue, $to <- &$state_pipe_execute, $guard <- (operands_ready == true)) {
        $current_state <- &$state_pipe_execute;
    }
    $transition: ($from <- &$state_pipe_execute, $to <- &$state_pipe_flushed, $guard <- (branch_mispredict == true)) {
        $current_state <- &$state_pipe_flushed;
    }
    $transition: ($from <- &$state_pipe_execute, $to <- &$state_pipe_writeback, $guard <- (alu_done == true)) {
        $current_state <- &$state_pipe_writeback;
    }
    $transition: ($from <- &$state_pipe_writeback, $to <- &$state_pipe_commit_retired, $guard <- (is_rob_head == true)) {
        $current_state <- &$state_pipe_commit_retired;
    }
}
```

## 3. Traffic Controller Worker Dispatch State Machine (`tc_worker_dispatch_fsm`)
```vetra
$struct: $state_tc_nominal            { $id: 0; $name: "NOMINAL";            $queue_pct: uint8; }
$struct: $state_tc_steal_balancing    { $id: 1; $name: "STEAL_BALANCING";    $steal_rate: uint32; }
$struct: $state_tc_backpressure_stall { $id: 2; $name: "BACKPRESSURE_STALL"; $stalled_stages: uint16; }
$struct: $state_tc_autoscale_expand   { $id: 3; $name: "AUTOSCALE_EXPAND";   $active_workers: uint16; }
$struct: $state_tc_drain_recover      { $id: 4; $name: "DRAIN_RECOVER";      }

$stmac: ($name <- "tc_worker_dispatch_fsm"; $model <- "timed-automata") {
    $current_state: &$state_tc_nominal;

    $transition: ($from <- &$state_tc_nominal, $to <- &$state_tc_steal_balancing, $guard <- (worker_skew > 25)) {
        $current_state <- &$state_tc_steal_balancing;
    }
    $transition: ($from <- &$state_tc_steal_balancing, $to <- &$state_tc_backpressure_stall, $guard <- (queue_depth >= high_watermark)) {
        $current_state <- &$state_tc_backpressure_stall;
    }
    $transition: ($from <- &$state_tc_backpressure_stall, $to <- &$state_tc_autoscale_expand, $guard <- (sustained_pressure_ms > 5)) {
        $current_state <- &$state_tc_autoscale_expand;
    }
    $transition: ($from <- &$state_tc_autoscale_expand, $to <- &$state_tc_drain_recover, $guard <- (queue_depth <= low_watermark)) {
        $current_state <- &$state_tc_drain_recover;
    }
    $transition: ($from <- &$state_tc_drain_recover, $to <- &$state_tc_nominal, $guard <- (workers_balanced == true)) {
        $current_state <- &$state_tc_nominal;
    }
}
```

---

# 7. ATTACHING `$std::routines` STATE MACHINES & PIPELINES VIA `$@`

Any `$stmac` definition or transition step can be decorated atop its header with `$@` to attach supervisory state machines (`stmac_tc_watermark_orchestrator_fsm`, `stmac_microprocessor_pipeline_fsm`) or pre-built `$pl` pipelines (`pl_parallel_superscalar_rob_8w`) from `$default` `$std::routines`. All states remain strictly declared as individual `$struct: $state_...` blocks:

```vetra
$struct: $state_job_ready   { $id: 0; $name: "JOB_READY"; }
$struct: $state_job_running { $id: 1; $name: "JOB_RUNNING"; }

$@ stmac_tc_watermark_orchestrator_fsm
$@ pl_serial_5stage_forwarded
$stmac: ($name <- "decorated_worker_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_job_ready;
    $transition: ($from <- &$state_job_ready, $to <- &$state_job_running, $guard <- (start == true)) {
        $current_state <- &$state_job_running;
    }
}
```

## 1. Lock-Free Hierarchical State Machine Event Dispatch Pipeline (`$pl`)

```vetra
$pl: ($name <- "stmac_event_dispatch_pipeline"; $threading <- SISE; $pipelining <- serial; $issue_width <- 1) {
    $tc: "stmac_tc_governor";
    $stage: "IF"  <- $nano_routine:"pop_event_ring"()            |> $latch[IF_ID];
    $stage: "ID"  <- $nano_routine:"lookup_jump_table_slot"()    |> $latch[ID_EX];
    $stage: "EX"  <- $nano_routine:"evaluate_transition_guard"() |> $latch[EX_MEM];
    $stage: "MEM" <- $micro_routine:"run_exit_entry_actions"()   |> $latch[MEM_WB];
    $stage: "WB"  <- $nano_routine:"commit_active_state_tag"();
}
```

---

# 8. TENSOR GRAPH LOWERING & EINSTEIN CONTRACTION STATE MACHINES

The [Tensor Engine](../engines/tensor-engine.md) (`tensor-engine.md`) models tensor computational graph capture, kernel fusion, zero-memory `$diagconv` virtual views, and `$einsum` contraction paths using formal `$stmac` state machines where **every state is strictly declared as an individual `$struct: $state_*`** (`E4001`):

```vetra
$struct: $state_tg_captured      { u64 graph_id; u32 op_count; }
$struct: $state_tg_fusing        { u32 fused_clusters; bool has_matmul; }
$struct: $state_tg_einsum_plan   { str equation; u64 flop_estimate; }
$struct: $state_tg_diag_strided  { u64 tensor_id; usize added_rank; }
$struct: $state_tg_dispatched    { u64 stream_id; u64 tc_coord; }
$struct: $state_tg_reclaimed     { u64 freed_bytes; u64 got_epoch; }

$stmac: ($name <- "tensor_graph_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_tg_captured;

    $transition: ($from <- &$state_tg_captured, $to <- &$state_tg_fusing, $guard <- (ast_ready == true)) {
        $current_state <- &$state_tg_fusing;
    }
    $transition: ($from <- &$state_tg_fusing, $to <- &$state_tg_diag_strided, $guard <- (has_diagconv == true)) {
        $current_state <- &$state_tg_diag_strided;
    }
    $transition: ($from <- &$state_tg_fusing, $to <- &$state_tg_einsum_plan, $guard <- (has_einsum == true)) {
        $current_state <- &$state_tg_einsum_plan;
    }
    $transition: ($from <- &$state_tg_fusing, $to <- &$state_tg_dispatched, $guard <- (kernels_fused == true)) {
        $current_state <- &$state_tg_dispatched;
    }
    $transition: ($from <- &$state_tg_diag_strided, $to <- &$state_tg_dispatched, $guard <- (strides_bound == true)) {
        $current_state <- &$state_tg_dispatched;
    }
    $transition: ($from <- &$state_tg_einsum_plan, $to <- &$state_tg_dispatched, $guard <- (contraction_tree_built == true)) {
        $current_state <- &$state_tg_dispatched;
    }
    $transition: ($from <- &$state_tg_dispatched, $to <- &$state_tg_reclaimed, $guard <- (execution_complete == true)) {
        $current_state <- &$state_tg_reclaimed;
    }
}
```



---

# 9. POLYNOMIAL FACTORIZATION & SPECTRAL MATRIX SOLVER STATE MACHINES (`$stmac`)

To maintain the fundamental state-machine struct invariant (`E4001`), the iterative decomposition and polynomial solving pipelines ([`containers-vector,matrix,tensor-and-polynomials.md`](containers-vector,matrix,tensor-and-polynomials.md)) define every lifecycle phase as an individual `$struct: $state_*`:

```vetra
// Explicit Structs for Each Individual Solver State (E4001 compliance)
$struct: $state_solver_init {
    $field: problem_dim: u32,
    $field: tolerance: f64
}

$struct: $state_solver_triangularizing {
    $field: householder_reflector_step: u32,
    $field: norm_subdiag: f64
}

$struct: $state_solver_qr_sweeping {
    $field: current_sweep: u32,
    $field: wilkinson_shift: f64
}

$struct: $state_solver_companion_extracted {
    $field: polynomial_degree: u32,
    $field: trace_companion: f64
}

$struct: $state_solver_converged {
    $field: total_iterations: u32,
    $field: residual_error: f64
}

$struct: $state_solver_faulted {
    $field: error_code: u32, // E9104 (ERR_MAT_SINGULAR) or E9108 (ERR_POLY_ZERO_DIVISOR)
    $field: failure_reason: str
}

// Formal State Machine Orchestrating the Spectral / Polynomial Pipeline
$stmac: ($name <- "spectral_polynomial_solver_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_solver_init;

    $transition: ($from <- &$state_solver_init, $to <- &$state_solver_triangularizing, $guard <- (is_matrix == true)) {
        $current_state <- &$state_solver_triangularizing;
    }
    $transition: ($from <- &$state_solver_init, $to <- &$state_solver_companion_extracted, $guard <- (is_polynomial == true)) {
        $current_state <- &$state_solver_companion_extracted;
    }
    $transition: ($from <- &$state_solver_companion_extracted, $to <- &$state_solver_triangularizing, $guard <- (companion_matrix_built == true)) {
        $current_state <- &$state_solver_triangularizing;
    }
    $transition: ($from <- &$state_solver_triangularizing, $to <- &$state_solver_qr_sweeping, $guard <- (hessenberg_form_ready == true)) {
        $current_state <- &$state_solver_qr_sweeping;
    }
    $transition: ($from <- &$state_solver_qr_sweeping, $to <- &$state_solver_converged, $guard <- (residual < tolerance)) {
        $current_state <- &$state_solver_converged;
    }
    $transition: ($from <- &$state_solver_qr_sweeping, $to <- &$state_solver_faulted, $guard <- (max_iterations_exceeded == true)) {
        $current_state <- &$state_solver_faulted;
    }
}
```


---

# 10. SUPPLEMENTAL REFERENCE: CROSS-LANGUAGE COMPARISON, INVARIANTS & TESTING

## 1. Cross-Language State Machine Comparison

| Concept | Vetra | C | C++ | Python | Rust | Java |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| State machine construct | First-class `$stmac` | `enum` + `switch` | `std::variant` + `std::visit` / Boost.SML | `transitions` / `enum` + `match` | Typestate structs / `enum` + `match` | `Enum` state pattern / Spring Statemachine |
| Per-state payload | Mandatory `$struct: $state_*` (`E4001`) | `union` in `struct` | `std::variant<States...>` | Dataclass per state | `enum` tuple/struct variants | Sealed interface + `record`s |
| Transition guards | First-class `$guard` | `if` inside `case` | `if` / Boost.SML guards | Guard callbacks | `match` `if` guards | Guard predicates |
| Stochastic / Continuous | Built-in `markov-chain`, continuous, chaotic | Manual ODE/RNG | Boost.Odeint | SciPy `solve_ivp` | `ode_solvers` crates | Apache Commons Math |
| Live trace / dump | `vetra debug --stmac-trace`, `--dump-state-machine` | Manual logging | Manual / Graphviz | Graphviz export | Manual | JMX / Graphviz |

## 2. Invariants, Edge Cases & Thread-Safety
1. **`E4001` State-Struct Invariant**: Every state referenced in `$states`, `$initial`, `$terminal`, or `$transition` MUST be an individual `$struct: $state_*`. Using raw integers, strings, or inline anonymous structs triggers `E4001`.
2. **Guard Determinism**: In `finite-state-machines` and `DFA` models, overlapping `$guard` predicates from the same source state without explicit priority order are flagged by `vetra check --strict-stmac`.
3. **Concurrent Transitions & `@stmac.*` Mutation**: Concurrent `$stmac` event dispatch uses atomic compare-and-swap on the active state pointer; dynamic `@stmac.add` / `@stmac.chg` / `@stmac.rm` updates synchronize via Epoch-Based Reclamation (EBR) / RCU so in-flight transitions never observe torn transition tables.
4. **Numerical Stability in Continuous/Chaotic `$stmac`**: Continuous ODE/PDE state machines track step-size error and trigger Lyapunov divergence guards (`>>>`) before `NaN`/`Inf` propagation.

## 3. Testing, Visualization & Cross-Links
- **Visualization**: Emit DOT/Mermaid graphs of all `$stmac` machines via `vetrac compile --dump-state-machine`.
- **Runtime Trace**: Inspect live transitions and `$state_*` payloads via `vetra debug --stmac-trace` (`stmac list`, `stmac history <id>`).
- **Testing**: Assert every reachable state, every `$guard` boundary (true/false), invalid transition rejection, and `$state_*` payload preservation across transitions.
- **Cross-Links**:
  - Keywords & state-machine reference: [`language-keywords-and-state-machines-reference.md`](language-keywords-and-state-machines-reference.md)
  - Debug CLI (`--stmac-trace`): [`vetra-debug-execute-and-checkpoint-cli.md`](../cli/vetra-debug-execute-and-checkpoint-cli.md)
  - Fault recovery `$stmac`: [`error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md)
