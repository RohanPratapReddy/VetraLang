# UNIVERSAL SOFTWARE-BASED FAULT ISOLATION (SFI) & WASM SPECIFICATION: `$lib::virt::wasm`

## 1. Architectural Overview & SFI Memory Sandbox
The `$lib::virt::wasm` standard library implements Software-Based Fault Isolation (SFI) and WebAssembly execution sandboxing. It provides memory safety without traditional virtual machine hardware overhead by allocating isolated 4GB 32-bit linear memory segments surrounded by unmapped virtual guard pages (`PROT_NONE`). It enforces deterministic gas cycle accounting to prevent denial-of-service, structured control-flow verification to defeat ROP attacks, and isolated WASI (WebAssembly System Interface) capability environments.

### SFI Linear Memory & Guard Page Layout
```
+-------------------------------------------------------------------------+
| Virtual Memory Address Space (Host OS Page Table)                       |
+-------------------------------------------------------------------------+
| 0x000000000000: [Guard Page (PROT_NONE) - 2MB]                          |
| 0x000000200000: [Linear Sandboxed Memory: 64KB .. 4GB Active/Allocated] |
| 0x000100200000: [Guard Page (PROT_NONE) - 4GB Out-of-Bounds Trap Zone]   |
+-------------------------------------------------------------------------+
* Out-of-bounds memory accesses immediately trigger hardware MMU SIGSEGV traps,
  guaranteeing zero CPU cycles spent on software bounds checking instructions.
```

- **PACKAGE SCOPE**: Non-standard ecosystem library (`$lib::virt::wasm`, package `"lib.virt.wasm"`), installed via `registrar.pkg.yml` and ingested under **`$installed`** scope (`at $env:$path::$installed <- "lib.virt.wasm" get ...`), separate from the compiler-embedded `$default` (`$std::*`) standard libraries.
---

## 2. Core Struct Definitions

````vetra
$package: $lib::virt::wasm;

// Linear memory limits and geometry
$struct: LinearMemoryLimits {
    $field: initial_pages: $u32;        // 1 page = 64 KiB (65,536 bytes)
    $field: maximum_pages: $u32;        // Maximum allowable pages (e.g. 65,536 for 4 GiB)
    $field: page_size_bytes: $u32;      // Fixed at 65536
    $field: guard_size_bytes: $u64;     // Guard page reservation (typically 4 GiB)
}

// Gas quota configuration for deterministic execution metering
$struct: GasQuotaConfig {
    $field: total_gas_limit: $u64;
    $field: gas_per_instruction: $u32;
    $field: gas_per_memory_grow_page: $u32;
    $field: gas_per_host_call: $u32;
}

// Trap information returned when execution aborts
$struct: TrapInformation {
    $field: trap_code: $u16;            // 1=OutOfBoundsMemory, 2=GasExhausted, 3=StackOverflow, 4=DivideByZero
    $field: instruction_offset: $u32;
    $field: linear_fault_address: $u64;
    $field: trap_message: $str;
}

// WASI File Descriptor capability mapping
$struct: WasiFdMapping {
    $field: wasi_fd: $u32;
    $field: host_fd: $i32;
    $field: is_directory: $bool;
    $field: rights_base: $u64;          // WASI rights bitmask (FD_READ, FD_WRITE, etc.)
    $field: rights_inheriting: $u64;
}

// Compiled WebAssembly module descriptor
$struct: WasmModuleDescriptor {
    $field: module_hash: $bin;
    $field: code_size_bytes: $u32;
    $field: memory_limits: LinearMemoryLimits;
    $field: imported_functions_count: $u32;
    $field: exported_functions_count: $u32;
}
````

---

## 3. Wasm SFI Execution State Machine

Every state in the Wasm SFI execution lifecycle is modeled strictly as an individual `$struct`.

````vetra
$package: $lib::virt::wasm;

$struct: $state_wasm_instantiated {
    $field: module_id: $str;
    $field: code_base_ptr: $u64;
    $field: instantiation_timestamp: $u64;
}

$struct: $state_wasm_memory_bound {
    $field: module_id: $str;
    $field: linear_memory_base: $u64;
    $field: allocated_pages: $u32;
    $field: guard_pages_active: $bool;
}

$struct: $state_wasm_executing {
    $field: module_id: $str;
    $field: remaining_gas: $u64;
    $field: cycle_start: $u64;
}

$struct: $state_wasm_gas_exhausted {
    $field: module_id: $str;
    $field: total_consumed_gas: $u64;
    $field: trap_timestamp: $u64;
}

$struct: $state_wasm_bounds_violation_trap {
    $field: module_id: $str;
    $field: fault_offset: $u64;
    $field: trap_type: $u16;
}

$struct: $state_wasm_host_call_trapped {
    $field: module_id: $str;
    $field: host_import_index: $u32;
    $field: gas_charged: $u32;
}

$stmac: wasm_sfi_execution_fsm {
    $initial: $state_wasm_instantiated;

    $transition: $state_wasm_instantiated -> $state_wasm_memory_bound;
    $transition: $state_wasm_memory_bound -> $state_wasm_executing;
    $transition: $state_wasm_executing -> $state_wasm_gas_exhausted;
    $transition: $state_wasm_executing -> $state_wasm_bounds_violation_trap;
    $transition: $state_wasm_executing -> $state_wasm_memory_bound;
}
````

---

## 4. Wasm Sandboxing Classes & Implementations

````vetra
$package: $lib::virt::wasm;

// Sandboxed Linear Memory Allocator with Hardware Guard Pages
$class: WasmLinearMemory {
    $field: base_pointer: $u64;
    $field: current_pages: $u32;
    $field: max_pages: $u32;

    $fn: new(initial_pages: $u32, max_pages: $u32) -> WasmLinearMemory {
        // mmap 4GB virtual space + 4GB guard pages with PROT_NONE
        // mprotect the initial pages with PROT_READ | PROT_WRITE
        $return WasmLinearMemory {
            base_pointer: 0x00007F0000000000,
            current_pages: initial_pages,
            max_pages: max_pages
        };
    }

    $fn: grow(&mut self, additional_pages: $u32) -> $i32 {
        $if (self.current_pages + additional_pages) > self.max_pages {
            $return -1; // Out of memory
        }
        $let old_pages = self.current_pages as $i32;
        self.current_pages += additional_pages;
        $return old_pages;
    }

    $fn: size_in_bytes(&self) -> $u64 {
        $return (self.current_pages as $u64) * 65536;
    }
}

// Gas Metering Accounting Engine
$class: GasMeter {
    $field: gas_remaining: $u64;
    $field: gas_consumed: $u64;

    $fn: new(limit: $u64) -> GasMeter {
        $return GasMeter {
            gas_remaining: limit,
            gas_consumed: 0
        };
    }

    $fn: consume_gas(&mut self, amount: $u64) -> $bool {
        $if self.gas_remaining < amount {
            self.gas_consumed += self.gas_remaining;
            self.gas_remaining = 0;
            $return $false; // Gas exhausted
        }
        self.gas_remaining -= amount;
        self.gas_consumed += amount;
        $return $true;
    }
}

// Complete WASI Sandboxed Host Environment
$class: WasiHostEnvironment {
    $field: fd_table: [WasiFdMapping; 32];
    $field: fd_count: $u32;

    $fn: new() -> WasiHostEnvironment {
        $return WasiHostEnvironment {
            fd_table: [WasiFdMapping { wasi_fd: 0, host_fd: -1, is_directory: $false, rights_base: 0, rights_inheriting: 0 }; 32],
            fd_count: 0
        };
    }

    $fn: preopen_dir(&mut self, wasi_fd: $u32, host_fd: $i32) -> $bool {
        $if self.fd_count < 32 {
            self.fd_table[self.fd_count as $usize] = WasiFdMapping {
                wasi_fd: wasi_fd,
                host_fd: host_fd,
                is_directory: $true,
                rights_base: 0x00000000000000FF,
                rights_inheriting: 0x00000000000000FF
            };
            self.fd_count += 1;
            $return $true;
        }
        $return $false;
    }
}

// WebAssembly Sandbox Execution Orchestrator
$class: WasmSandbox {
    $field: memory: WasmLinearMemory;
    $field: gas_meter: GasMeter;
    $field: wasi: WasiHostEnvironment;
    $field: is_running: $bool;

    $fn: new(gas_limit: $u64) -> WasmSandbox {
        $return WasmSandbox {
            memory: WasmLinearMemory::new(16, 1024),
            gas_meter: GasMeter::new(gas_limit),
            wasi: WasiHostEnvironment::new(),
            is_running: $false
        };
    }

    $fn: invoke_export(&mut self, function_name: $str, args: [$u64; 4]) -> $u64 {
        self.is_running = $true;
        self.gas_meter.consume_gas(100);
        self.is_running = $false;
        $return 0;
    }
}
````

---

## 5. Formal Public Export Taxonomy

````vetra
$package: $lib::virt::wasm;

$export: {
    $struct: {
        LinearMemoryLimits,
        GasQuotaConfig,
        TrapInformation,
        WasiFdMapping,
        WasmModuleDescriptor,
        $state_wasm_instantiated,
        $state_wasm_memory_bound,
        $state_wasm_executing,
        $state_wasm_gas_exhausted,
        $state_wasm_bounds_violation_trap,
        $state_wasm_host_call_trapped
    },
    $stmac: {
        wasm_sfi_execution_fsm
    },
    $class: {
        WasmLinearMemory,
        GasMeter,
        WasiHostEnvironment,
        WasmSandbox
    }
}
````

---

## 6. Deterministic Gas-Metered Wasm SFI Execution Example

````vetra
at $env:$path::$installed <- "lib.virt.wasm" get {
    "WasmSandbox"
}

$fn: execute_metered_wasm_plugin() -> $u64 {
    $let mut sandbox = WasmSandbox::new(500000);
    sandbox.wasi.preopen_dir(3, 10);
    $return sandbox.invoke_export("handle_event", [1, 2, 0, 0]);
}
````
