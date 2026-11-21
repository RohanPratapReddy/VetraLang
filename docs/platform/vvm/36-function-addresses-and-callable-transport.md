# VVM: FUNCTION ADDRESSES AND CALLABLE TRANSPORT

- **NOTE**: Status **IMPLEMENTED** for the transport rule (`vetra/platform/vbf/transport/work.vtra`); the interpreter execution of `faddr` and `call.ind` is **not built** (section 3).

## 1. Rule

A function address (the result of `faddr`, the operand of `call.ind`) is meaningful in one process only. It never crosses hosts, images or the transport: a callable travels by **catalog name** or **semantic hash** through a closed table of the receiver (the functions the receiver has loaded or can resolve through the function catalog), and the receiver turns the reference into a local address itself. A name or hash that the closed table does not contain is refused by the receiver.

## 2. Enforcement

Job messages with flag bit 1 (`VBF_TRANSPORT_JOB_CALLABLES`) carry tagged argument records: plain bytes, callable by name (1 to 64 identifier bytes), callable by hash (32 bytes), and the tag for a raw address, which is refused with `ERR_VBF_TRANSPORT_RAW_ADDRESS` (14951) by the sender (`vbf_transport_job_send`), by the receiver (`vbf_transport_job_receive`) and by `vbf_transport_args_scan`. Malformed records are `ERR_VBF_TRANSPORT_BAD_JOB`. Tests: `tests/platform/vbf/check_transport.vtra`.

## 3. Interpreter status

The interpreter (`vetra/platform/vvm/interpreter`) executes the integer bytecode of its own instruction set; `CALL_INDIR` is a reserved row (profile P1, roles undefined) and no `faddr` row exists. Planned design: a new flow class for indirect calls (callee register, declared argument count checked against the callee at run time, same window rules as `CALL_DIRECT`), a `FADDR` row producing a tagged guest function index, a trap for a value that is not a function address, and assembler, disassembler and verifier support. Executing VBF float, number theory, complex, vector and atomic operations needs a VBF-to-bytecode path that does not exist yet.
