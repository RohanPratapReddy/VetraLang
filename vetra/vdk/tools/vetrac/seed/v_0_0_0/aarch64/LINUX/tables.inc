// ============================================================================
// OUTPUT, PATCHES AND SYMBOL TABLES (part of seed.s)
// ============================================================================
// emit_u32(w0 = instruction word); leaf
emit_u32:
    LDG x10, code_pos
    ldr x11, =CODE_LIMIT
    cmp x10, x11
    b.ge fail_arena
    LDG x11, code_buf
    str w0, [x11, x10]
    add x10, x10, #4
    STG x10, code_pos
    ret

// emit_imm(x0 = register, x1 = value): movz and three movk, always four words
emit_imm:
    ENTER
    mov x19, x0
    mov x20, x1
    and x0, x20, #0xFFFF
    lsl x0, x0, #5
    ldr x10, =0xD2800000
    orr x0, x0, x10
    orr x0, x0, x19
    bl emit_u32
    ubfx x0, x20, #16, #16
    lsl x0, x0, #5
    ldr x10, =0xF2A00000
    orr x0, x0, x10
    orr x0, x0, x19
    bl emit_u32
    ubfx x0, x20, #32, #16
    lsl x0, x0, #5
    ldr x10, =0xF2C00000
    orr x0, x0, x10
    orr x0, x0, x19
    bl emit_u32
    ubfx x0, x20, #48, #16
    lsl x0, x0, #5
    ldr x10, =0xF2E00000
    orr x0, x0, x10
    orr x0, x0, x19
    bl emit_u32
    LEAVE

// patch_branch(x0 = position of a b, bl or cbz placeholder, x1 = target position); leaf
patch_branch:
    LDG x10, code_buf
    ldr w11, [x10, x0]
    sub x12, x1, x0
    asr x12, x12, #2
    lsr w13, w11, #24
    and w13, w13, #0x7F
    cmp w13, #0x14
    b.ne .Lpb_conditional
    and w12, w12, #0x3FFFFFF
    orr w11, w11, w12
    str w11, [x10, x0]
    ret
.Lpb_conditional:
    and w12, w12, #0x7FFFF
    orr w11, w11, w12, lsl #5
    str w11, [x10, x0]
    ret

// patch_imm16(x0 = position of a movz or movk with an empty field, x1 = value, its low sixteen bits are used); leaf
patch_imm16:
    LDG x10, code_buf
    ldr w11, [x10, x0]
    and w12, w1, #0xFFFF
    orr w11, w11, w12, lsl #5
    str w11, [x10, x0]
    ret

// branch_here(x0 = position of a placeholder): its target is the current position
branch_here:
    LDG x1, code_pos
    b patch_branch

// emit_branch_to(x0 = target position): an unconditional branch backwards
emit_branch_to:
    ENTER
    mov x19, x0
    LDG x20, code_pos
    OUT 0x14000000
    mov x0, x20
    mov x1, x19
    bl patch_branch
    LEAVE

// find_name(x0 = table, x1 = stride, x2 = offset of the name in a record, x3 = count, x4 = name) -> index or -1
find_name:
    ENTER
    add x19, x0, x2             // name of the first record
    mov x20, x1
    mov x21, x3
    mov x22, #0
    mov x15, x4
.Lfn_lp:
    cmp x22, x21
    b.ge .Lfn_none
    mul x0, x22, x20
    add x0, x0, x19
    mov x1, x15
    bl str_eq                   // leaves x15 alone
    cbnz x0, .Lfn_hit
    add x22, x22, #1
    b .Lfn_lp
.Lfn_hit:
    mov x0, x22
    LEAVE
.Lfn_none:
    mov x0, #-1
    LEAVE

// add_fn(x0 = name): records the function at the current position
add_fn:
    ENTER
    mov x1, x0
    LDG x19, fn_count
    cmp x19, #MAX_FNS
    b.ge fail_arena
    mov x10, #80
    mul x20, x19, x10
    LA x10, fns_tbl
    add x20, x20, x10
    mov x0, x20
    bl str_copy
    LDG x10, code_pos
    str x10, [x20, #64]
    add x19, x19, #1
    STG x19, fn_count
    LEAVE

// add_call_patch(x0 = position of a bl, x1 = name)
add_call_patch:
    ENTER
    mov x19, x0
    mov x20, x1
    LDG x21, call_patch_cnt
    cmp x21, #MAX_CALLS
    b.ge fail_arena
    mov x10, #72
    mul x22, x21, x10
    LA x10, call_patches
    add x22, x22, x10
    str x19, [x22]
    add x0, x22, #8
    mov x1, x20
    bl str_copy
    add x21, x21, #1
    STG x21, call_patch_cnt
    LEAVE

resolve_all_calls:
    ENTER
    mov x19, #0
.Lrc_lp:
    LDG x10, call_patch_cnt
    cmp x19, x10
    b.ge .Lrc_done
    mov x10, #72
    mul x20, x19, x10
    LA x10, call_patches
    add x20, x20, x10
    LA x0, fns_tbl
    mov x1, #80
    mov x2, #0
    LDG x3, fn_count
    add x4, x20, #8
    bl find_name
    tbnz x0, #63, fail_boot_004
    mov x10, #80
    mul x0, x0, x10
    LA x10, fns_tbl
    add x10, x10, x0
    ldr x1, [x10, #64]
    ldr x0, [x20]
    bl patch_branch
    add x19, x19, #1
    b .Lrc_lp
.Lrc_done:
    LEAVE

// add_str_patch(x0 = position of the four words, x1 = offset in the string data); leaf
add_str_patch:
    LDG x10, str_patch_cnt
    cmp x10, #MAX_STRFIX
    b.ge fail_arena
    LA x11, str_patches
    add x11, x11, x10, lsl #4
    stp x0, x1, [x11]
    add x10, x10, #1
    STG x10, str_patch_cnt
    ret

// the strings follow the code in the image: address = 0x400078 + length of the code + offset
resolve_all_strings:
    ENTER
    mov x19, #0
.Lrs_lp:
    LDG x10, str_patch_cnt
    cmp x19, x10
    b.ge .Lrs_done
    LA x10, str_patches
    add x10, x10, x19, lsl #4
    ldr x20, [x10]              // position
    ldr x21, [x10, #8]          // offset
    ldr x10, =0x400078
    add x21, x21, x10
    LDG x10, code_pos
    add x21, x21, x10
    mov x0, x20
    mov x1, x21
    bl patch_imm16
    add x0, x20, #4
    lsr x1, x21, #16
    bl patch_imm16
    add x0, x20, #8
    lsr x1, x21, #32
    bl patch_imm16
    add x0, x20, #12
    lsr x1, x21, #48
    bl patch_imm16
    add x19, x19, #1
    b .Lrs_lp
.Lrs_done:
    LEAVE

// find_struct(x0 = name) -> index or -1
find_struct:
    mov x4, x0
    LA x0, structs_tbl
    mov x1, #80
    mov x2, #0
    LDG x3, struct_count
    b find_name

// struct_rec(x0 = index) -> address of the record; leaf
struct_rec:
    mov x10, #80
    mul x0, x0, x10
    LA x10, structs_tbl
    add x0, x0, x10
    ret

// add_struct(x0 = name) -> index
add_struct:
    ENTER
    mov x20, x0
    LDG x19, struct_count
    cmp x19, #MAX_STRUCTS
    b.ge fail_arena
    mov x0, x19
    bl struct_rec
    mov x21, x0
    mov x1, x20
    bl str_copy
    str xzr, [x21, #64]
    str xzr, [x21, #72]
    add x10, x19, #1
    STG x10, struct_count
    mov x0, x19
    LEAVE

// add_field(x0 = struct index, x1 = name, x2 = byte offset)
add_field:
    ENTER
    mov x19, x0
    mov x20, x1
    mov x21, x2
    LDG x22, field_count
    cmp x22, #MAX_FIELDS
    b.ge fail_arena
    mov x10, #80
    mul x0, x22, x10
    LA x10, fields_tbl
    add x0, x0, x10
    str x19, [x0]
    str x21, [x0, #8]
    add x0, x0, #16
    mov x1, x20
    bl str_copy
    add x22, x22, #1
    STG x22, field_count
    LEAVE

// find_field(x0 = struct index, x1 = name) -> byte offset or -1
find_field:
    ENTER
    mov x19, x0
    mov x20, x1
    mov x21, #0
.Lffld_lp:
    LDG x10, field_count
    cmp x21, x10
    b.ge .Lffld_none
    mov x10, #80
    mul x22, x21, x10
    LA x10, fields_tbl
    add x22, x22, x10
    ldr x10, [x22]
    cmp x10, x19
    b.ne .Lffld_next
    add x0, x22, #16
    mov x1, x20
    bl str_eq
    cbnz x0, .Lffld_hit
.Lffld_next:
    add x21, x21, #1
    b .Lffld_lp
.Lffld_hit:
    ldr x0, [x22, #8]
    LEAVE
.Lffld_none:
    mov x0, #-1
    LEAVE

// local_rec(x0 = index) -> address of the record; leaf
local_rec:
    mov x10, #96
    mul x0, x0, x10
    LA x10, locals_tbl
    add x0, x0, x10
    ret

// find_local(x0 = name) -> index or -1, the newest first
find_local:
    ENTER
    mov x20, x0
    LDG x19, local_count
.Lfl_lp:
    subs x19, x19, #1
    b.mi .Lfl_none
    mov x0, x19
    bl local_rec
    mov x1, x20
    bl str_eq
    cbz x0, .Lfl_lp
    mov x0, x19
    LEAVE
.Lfl_none:
    mov x0, #-1
    LEAVE

// local_named(x0 = name) -> address of the record of that local; the name must be known
local_named:
    ENTER
    bl find_local
    tbnz x0, #63, fail_boot_004
    bl local_rec
    LEAVE

// add_local(x0 = name, x1 = slots, x2 = width, x3 = signed, x4 = struct index) -> frame offset (the lowest slot)
add_local:
    ENTER
    mov x19, x1
    mov x20, x2
    mov x21, x3
    mov x22, x4
    mov x1, x0
    LDG x0, local_count
    cmp x0, #MAX_LOCALS
    b.ge fail_arena
    bl local_rec
    str x0, [sp, #-16]!
    bl str_copy
    ldr x11, [sp], #16
    LDG x10, stack_slots
    add x10, x10, x19
    STG x10, stack_slots
    lsl x10, x10, #3
    str x10, [x11, #64]
    str x20, [x11, #72]
    str x21, [x11, #80]
    str x22, [x11, #88]
    LDG x12, local_count
    add x12, x12, #1
    STG x12, local_count
    mov x0, x10
    LEAVE

// get_or_add_label(x0 = name) -> address of the record
get_or_add_label:
    ENTER
    mov x19, x0
    mov x4, x0
    LA x0, labels_tbl
    mov x1, #72
    mov x2, #0
    LDG x3, label_count
    bl find_name
    tbz x0, #63, .Lgl_known
    LDG x0, label_count
    cmp x0, #MAX_LABELS
    b.ge fail_arena
    add x10, x0, #1
    STG x10, label_count
    mov x10, #72
    mul x20, x0, x10
    LA x10, labels_tbl
    add x20, x20, x10
    mov x0, x20
    mov x1, x19
    bl str_copy
    mov x10, #-1
    str x10, [x20, #64]
    mov x0, x20
    LEAVE
.Lgl_known:
    mov x10, #72
    mul x0, x0, x10
    LA x10, labels_tbl
    add x0, x0, x10
    LEAVE

// add_lbl_patch(x0 = position of a b placeholder, x1 = address of the label record); leaf
add_lbl_patch:
    LDG x10, lbl_patch_cnt
    cmp x10, #MAX_LBLFIX
    b.ge fail_arena
    LA x11, lbl_patches
    add x11, x11, x10, lsl #4
    stp x0, x1, [x11]
    add x10, x10, #1
    STG x10, lbl_patch_cnt
    ret

resolve_fn_labels:
    ENTER
    mov x19, #0
.Lrfl_lp:
    LDG x10, lbl_patch_cnt
    cmp x19, x10
    b.ge .Lrfl_done
    LA x10, lbl_patches
    add x10, x10, x19, lsl #4
    ldr x0, [x10]
    ldr x11, [x10, #8]
    ldr x1, [x11, #64]
    tbnz x1, #63, fail_boot_004
    bl patch_branch
    add x19, x19, #1
    b .Lrfl_lp
.Lrfl_done:
    LEAVE
.ltorg

// ============================================================================
// FRAME ACCESS: x16 = x29 - offset, in four words for every offset
// ============================================================================
// emit_ea(x0 = frame offset)
emit_ea:
    ENTER
    mov x19, x0
    and x0, x19, #0xFFFF
    lsl x0, x0, #5
    ldr x10, =0xD2800010        // movz x16
    orr x0, x0, x10
    bl emit_u32
    ubfx x0, x19, #16, #16
    lsl x0, x0, #5
    ldr x10, =0xF2A00010        // movk x16, lsl 16
    orr x0, x0, x10
    bl emit_u32
    OUT 0xCB1003B0              // sub x16, x29, x16
    LEAVE

// emit_load_local(x0 = offset): ldr x0, [x16]
emit_load_local:
    ENTER
    bl emit_ea
    OUT 0xF9400200
    LEAVE

// emit_store_local(x0 = offset): str x0, [x16]
emit_store_local:
    ENTER
    bl emit_ea
    OUT 0xF9000200
    LEAVE

// emit_addr_local(x0 = offset): mov x0, x16
emit_addr_local:
    ENTER
    bl emit_ea
    OUT 0xAA1003E0
    LEAVE

// emit_epilogue: mov sp, x29; ldp x29, x30, [sp], #16; ret
emit_epilogue:
    ENTER
    OUT 0x910003BF
    OUT 0xA8C17BFD
    OUT 0xD65F03C0
    LEAVE

// ============================================================================
// DETERMINISTIC ELF64 EXECUTABLE WRITER
// ============================================================================
write_elf64_output:
    ENTER
    LA x19, elf_hdr_buf
    mov x10, #0
.Lz_lp:
    str xzr, [x19, x10, lsl #3]
    add x10, x10, #1
    cmp x10, #15
    b.lt .Lz_lp
    ldr w10, =0x464C457F        // magic
    str w10, [x19]
    mov w10, #2                 // 64 bit
    strb w10, [x19, #4]
    mov w10, #1
    strb w10, [x19, #5]
    strb w10, [x19, #6]
    mov w10, #2                 // executable
    strh w10, [x19, #16]
    mov w10, #0xB7              // AArch64
    strh w10, [x19, #18]
    mov w10, #1
    str w10, [x19, #20]
    ldr x10, =0x400078
    str x10, [x19, #24]         // entry
    mov x10, #64
    str x10, [x19, #32]         // program headers
    mov w10, #64
    strh w10, [x19, #52]
    mov w10, #56
    strh w10, [x19, #54]
    mov w10, #1
    strh w10, [x19, #56]
    mov w10, #1                 // loadable, read and execute
    str w10, [x19, #64]
    mov w10, #5
    str w10, [x19, #68]
    mov x10, #0x400000
    str x10, [x19, #80]
    str x10, [x19, #88]
    LDG x10, code_pos
    LDG x11, rodata_pos
    add x10, x10, x11
    add x10, x10, #120
    str x10, [x19, #96]
    str x10, [x19, #104]
    mov x10, #0x10000           // alignment for any page size of the system
    str x10, [x19, #112]

    mov x0, #-100
    LDG x1, out_path
    mov x2, #0x241              // write only, create, truncate
    mov x3, #0x1ED
    mov x8, #SYS_OPENAT
    svc #0
    tbnz x0, #63, fail_usage
    mov x20, x0
    mov x1, x19
    mov x2, #120
    mov x8, #SYS_WRITE
    svc #0
    mov x0, x20
    LDG x1, code_buf
    LDG x2, code_pos
    mov x8, #SYS_WRITE
    svc #0
    LDG x2, rodata_pos
    cbz x2, .Lwe_mode
    mov x0, x20
    LDG x1, rodata_buf
    mov x8, #SYS_WRITE
    svc #0
.Lwe_mode:
    mov x0, x20
    mov x1, #0x1ED
    mov x8, #SYS_FCHMOD
    svc #0
    mov x0, x20
    mov x8, #SYS_CLOSE
    svc #0
    LEAVE
.ltorg
