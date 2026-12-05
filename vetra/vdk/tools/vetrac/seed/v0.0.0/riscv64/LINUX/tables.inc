# ============================================================================
# OUTPUT, PATCHES AND SYMBOL TABLES (part of seed.s)
# ============================================================================
# emit_u32(a0 = instruction word); leaf; changes t0, t1, t6
emit_u32:
    LDG t0, code_pos
    li t1, CODE_LIMIT
    JGE t0, t1, fail_arena
    LDG t1, code_buf
    add t1, t1, t0
    sw a0, 0(t1)
    addi t0, t0, 4
    STG t0, code_pos
    ret

# emit_li32(a0 = register, a1 = value of 32 bits, sign extended): lui and addiw, always two words
emit_li32:
    ENTER
    mv s1, a0
    mv s2, a1
    li t0, 0x800
    add t0, s2, t0
    srli t0, t0, 12
    li t1, 0xFFFFF
    and t0, t0, t1
    slli t0, t0, 12
    slli t1, s1, 7
    or t0, t0, t1
    ori a0, t0, 0x37
    call emit_u32
    li t0, 0xFFF
    and t0, s2, t0
    slli t0, t0, 20
    slli t1, s1, 15
    or t0, t0, t1
    slli t1, s1, 7
    or t0, t0, t1
    ori a0, t0, 0x1B
    call emit_u32
    LEAVE

# emit_imm(a0 = register, a1 = value): one word, two words, or the value byte by byte
emit_imm:
    ENTER
    mv s1, a0
    mv s2, a1
    li t0, 2048
    add t0, s2, t0
    li t1, 4096
    bltu t0, t1, .Lei_short
    sext.w t0, s2
    bne t0, s2, .Lei_long
    mv a0, s1
    mv a1, s2
    call emit_li32
    LEAVE
.Lei_short:
    li t0, 0xFFF
    and t0, s2, t0
    slli t0, t0, 20
    slli t1, s1, 7
    or t0, t0, t1
    ori a0, t0, 0x13            # addi rd, zero, value
    call emit_u32
    LEAVE
.Lei_long:
    srli t0, s2, 56
    slli t0, t0, 20
    slli t1, s1, 7
    or t0, t0, t1
    ori a0, t0, 0x13            # addi rd, zero, the highest byte
    call emit_u32
    slli s4, s1, 15             # rd as source and destination, with the opcode of the immediates
    slli t0, s1, 7
    or s4, s4, t0
    ori s4, s4, 0x13
    li s3, 48
.Lei_byte:
    li t0, 0x00801000           # slli rd, rd, 8
    or a0, s4, t0
    call emit_u32
    srl t0, s2, s3
    andi t0, t0, 0xFF
    slli t0, t0, 20
    li t1, 0x6000               # ori rd, rd, byte
    or t0, t0, t1
    or a0, s4, t0
    call emit_u32
    addi s3, s3, -8
    bgez s3, .Lei_byte
    LEAVE

# patch_li32(a0 = position of a lui and addiw (or auipc and jalr) with empty fields, a1 = value); leaf
patch_li32:
    LDG t0, code_buf
    add t0, t0, a0
    lw t1, 0(t0)
    li t2, 0x800
    add t2, a1, t2
    srli t2, t2, 12
    li t3, 0xFFFFF
    and t2, t2, t3
    slli t2, t2, 12
    or t1, t1, t2
    sw t1, 0(t0)
    lw t1, 4(t0)
    li t3, 0xFFF
    and t2, a1, t3
    slli t2, t2, 20
    or t1, t1, t2
    sw t1, 4(t0)
    ret

# patch_call(a0 = position of the auipc of a call, a1 = target position); leaf
patch_call:
    sub a1, a1, a0
    j patch_li32

# emit_call_words: auipc ra, 0 and jalr ra, 0(ra), to be patched
emit_call_words:
    ENTER
    OUT 0x00000097
    OUT 0x000080E7
    LEAVE

# patch_branch(a0 = position of a jal placeholder, a1 = target position); leaf; one megabyte each way
patch_branch:
    sub t0, a1, a0
    li t1, 0x100000
    add t2, t0, t1
    slli t1, t1, 1
    JGEU t2, t1, fail_arena
    srli t1, t0, 20
    andi t1, t1, 1
    slli t3, t1, 31
    srli t1, t0, 1
    andi t1, t1, 0x3FF
    slli t1, t1, 21
    or t3, t3, t1
    srli t1, t0, 11
    andi t1, t1, 1
    slli t1, t1, 20
    or t3, t3, t1
    srli t1, t0, 12
    andi t1, t1, 0xFF
    slli t1, t1, 12
    or t3, t3, t1
    LDG t1, code_buf
    add t1, t1, a0
    lw t2, 0(t1)
    or t2, t2, t3
    sw t2, 0(t1)
    ret

# branch_here(a0 = position of a placeholder): its target is the current position
branch_here:
    LDG a1, code_pos
    j patch_branch

# emit_branch_to(a0 = target position): an unconditional jump backwards
emit_branch_to:
    ENTER
    mv s1, a0
    LDG s2, code_pos
    OUT 0x0000006F
    mv a0, s2
    mv a1, s1
    call patch_branch
    LEAVE

# emit_push: addi sp, sp, -16; sd a0, 0(sp)
emit_push:
    ENTER
    OUT 0xFF010113
    OUT 0x00A13023
    LEAVE

# emit_pop(a0 = register): ld rd, 0(sp); addi sp, sp, 16
emit_pop:
    ENTER
    slli t0, a0, 7
    li a0, 0x00013003
    or a0, a0, t0
    call emit_u32
    OUT 0x01010113
    LEAVE

# find_name(a0 = table, a1 = stride, a2 = offset of the name in a record, a3 = count, a4 = name) -> index or -1
find_name:
    ENTER
    add s1, a0, a2              # name of the first record
    mv s2, a1
    mv s3, a3
    li s4, 0
.Lfn_lp:
    bge s4, s3, .Lfn_none
    mul a0, s4, s2
    add a0, a0, s1
    mv a1, a4
    call str_eq                 # leaves a4 alone
    bnez a0, .Lfn_hit
    addi s4, s4, 1
    j .Lfn_lp
.Lfn_hit:
    mv a0, s4
    LEAVE
.Lfn_none:
    li a0, -1
    LEAVE

# add_fn(a0 = name): records the function at the current position
add_fn:
    ENTER
    mv a1, a0
    LDG s1, fn_count
    li t0, MAX_FNS
    JGE s1, t0, fail_arena
    li t0, 80
    mul s2, s1, t0
    LA t0, fns_tbl
    add s2, s2, t0
    mv a0, s2
    call str_copy
    LDG t0, code_pos
    sd t0, 64(s2)
    addi s1, s1, 1
    STG s1, fn_count
    LEAVE

# add_call_patch(a0 = position of a call, a1 = name)
add_call_patch:
    ENTER
    mv s1, a0
    mv s2, a1
    LDG s3, call_patch_cnt
    li t0, MAX_CALLS
    JGE s3, t0, fail_arena
    li t0, 72
    mul s4, s3, t0
    LA t0, call_patches
    add s4, s4, t0
    sd s1, 0(s4)
    addi a0, s4, 8
    mv a1, s2
    call str_copy
    addi s3, s3, 1
    STG s3, call_patch_cnt
    LEAVE

resolve_all_calls:
    ENTER
    li s1, 0
.Lrc_lp:
    LDG t0, call_patch_cnt
    bge s1, t0, .Lrc_done
    li t0, 72
    mul s2, s1, t0
    LA t0, call_patches
    add s2, s2, t0
    LA a0, fns_tbl
    li a1, 80
    li a2, 0
    LDG a3, fn_count
    addi a4, s2, 8
    call find_name
    JLT a0, zero, fail_boot_004
    li t0, 80
    mul a0, a0, t0
    LA t0, fns_tbl
    add t0, t0, a0
    ld a1, 64(t0)
    ld a0, 0(s2)
    call patch_call
    addi s1, s1, 1
    j .Lrc_lp
.Lrc_done:
    LEAVE

# add_str_patch(a0 = position of the two words, a1 = offset in the string data); leaf
add_str_patch:
    LDG t0, str_patch_cnt
    li t1, MAX_STRFIX
    JGE t0, t1, fail_arena
    LA t1, str_patches
    slli t2, t0, 4
    add t1, t1, t2
    sd a0, 0(t1)
    sd a1, 8(t1)
    addi t0, t0, 1
    STG t0, str_patch_cnt
    ret

# the strings follow the code in the image: address = 0x400078 + length of the code + offset
resolve_all_strings:
    ENTER
    li s1, 0
.Lrs_lp:
    LDG t0, str_patch_cnt
    bge s1, t0, .Lrs_done
    LA t0, str_patches
    slli t1, s1, 4
    add t0, t0, t1
    ld a0, 0(t0)                # position
    ld a1, 8(t0)                # offset
    li t0, 0x400078
    add a1, a1, t0
    LDG t0, code_pos
    add a1, a1, t0
    call patch_li32
    addi s1, s1, 1
    j .Lrs_lp
.Lrs_done:
    LEAVE

# find_struct(a0 = name) -> index or -1
find_struct:
    mv a4, a0
    LA a0, structs_tbl
    li a1, 80
    li a2, 0
    LDG a3, struct_count
    j find_name

# struct_rec(a0 = index) -> address of the record; leaf; changes t0
struct_rec:
    li t0, 80
    mul a0, a0, t0
    LA t0, structs_tbl
    add a0, a0, t0
    ret

# add_struct(a0 = name) -> index
add_struct:
    ENTER
    mv s2, a0
    LDG s1, struct_count
    li t0, MAX_STRUCTS
    JGE s1, t0, fail_arena
    mv a0, s1
    call struct_rec
    mv s3, a0
    mv a1, s2
    call str_copy
    sd zero, 64(s3)
    sd zero, 72(s3)
    addi t0, s1, 1
    STG t0, struct_count
    mv a0, s1
    LEAVE

# add_field(a0 = struct index, a1 = name, a2 = byte offset)
add_field:
    ENTER
    mv s1, a0
    mv s2, a1
    mv s3, a2
    LDG s4, field_count
    li t0, MAX_FIELDS
    JGE s4, t0, fail_arena
    li t0, 80
    mul a0, s4, t0
    LA t0, fields_tbl
    add a0, a0, t0
    sd s1, 0(a0)
    sd s3, 8(a0)
    addi a0, a0, 16
    mv a1, s2
    call str_copy
    addi s4, s4, 1
    STG s4, field_count
    LEAVE

# find_field(a0 = struct index, a1 = name) -> byte offset or -1
find_field:
    ENTER
    mv s1, a0
    mv s2, a1
    li s3, 0
.Lffld_lp:
    LDG t0, field_count
    bge s3, t0, .Lffld_none
    li t0, 80
    mul s4, s3, t0
    LA t0, fields_tbl
    add s4, s4, t0
    ld t0, 0(s4)
    bne t0, s1, .Lffld_next
    addi a0, s4, 16
    mv a1, s2
    call str_eq
    bnez a0, .Lffld_hit
.Lffld_next:
    addi s3, s3, 1
    j .Lffld_lp
.Lffld_hit:
    ld a0, 8(s4)
    LEAVE
.Lffld_none:
    li a0, -1
    LEAVE

# local_rec(a0 = index) -> address of the record; leaf; changes t0
local_rec:
    li t0, 96
    mul a0, a0, t0
    LA t0, locals_tbl
    add a0, a0, t0
    ret

# find_local(a0 = name) -> index or -1, the newest first
find_local:
    ENTER
    mv s2, a0
    LDG s1, local_count
.Lfl_lp:
    addi s1, s1, -1
    bltz s1, .Lfl_none
    mv a0, s1
    call local_rec
    mv a1, s2
    call str_eq
    beqz a0, .Lfl_lp
    mv a0, s1
    LEAVE
.Lfl_none:
    li a0, -1
    LEAVE

# local_named(a0 = name) -> address of the record of that local; the name must be known
local_named:
    ENTER
    call find_local
    JLT a0, zero, fail_boot_004
    call local_rec
    LEAVE

# add_local(a0 = name, a1 = slots, a2 = width, a3 = signed, a4 = struct index) -> frame offset (the lowest slot)
add_local:
    ENTER
    mv s1, a1
    mv s2, a2
    mv s3, a3
    mv s4, a4
    mv a1, a0
    LDG a0, local_count
    li t0, MAX_LOCALS
    JGE a0, t0, fail_arena
    call local_rec
    addi sp, sp, -16
    sd a0, 0(sp)
    call str_copy
    ld t2, 0(sp)
    addi sp, sp, 16
    LDG t0, stack_slots
    add t0, t0, s1
    STG t0, stack_slots
    slli t0, t0, 3
    sd t0, 64(t2)
    sd s2, 72(t2)
    sd s3, 80(t2)
    sd s4, 88(t2)
    LDG t1, local_count
    addi t1, t1, 1
    STG t1, local_count
    mv a0, t0
    LEAVE

# get_or_add_label(a0 = name) -> address of the record
get_or_add_label:
    ENTER
    mv s1, a0
    mv a4, a0
    LA a0, labels_tbl
    li a1, 72
    li a2, 0
    LDG a3, label_count
    call find_name
    bgez a0, .Lgl_known
    LDG a0, label_count
    li t0, MAX_LABELS
    JGE a0, t0, fail_arena
    addi t0, a0, 1
    STG t0, label_count
    li t0, 72
    mul s2, a0, t0
    LA t0, labels_tbl
    add s2, s2, t0
    mv a0, s2
    mv a1, s1
    call str_copy
    li t0, -1
    sd t0, 64(s2)
    mv a0, s2
    LEAVE
.Lgl_known:
    li t0, 72
    mul a0, a0, t0
    LA t0, labels_tbl
    add a0, a0, t0
    LEAVE

# add_lbl_patch(a0 = position of a jal placeholder, a1 = address of the label record); leaf
add_lbl_patch:
    LDG t0, lbl_patch_cnt
    li t1, MAX_LBLFIX
    JGE t0, t1, fail_arena
    LA t1, lbl_patches
    slli t2, t0, 4
    add t1, t1, t2
    sd a0, 0(t1)
    sd a1, 8(t1)
    addi t0, t0, 1
    STG t0, lbl_patch_cnt
    ret

resolve_fn_labels:
    ENTER
    li s1, 0
.Lrfl_lp:
    LDG t0, lbl_patch_cnt
    bge s1, t0, .Lrfl_done
    LA t0, lbl_patches
    slli t1, s1, 4
    add t0, t0, t1
    ld a0, 0(t0)
    ld t1, 8(t0)
    ld a1, 64(t1)
    JLT a1, zero, fail_boot_004
    call patch_branch
    addi s1, s1, 1
    j .Lrfl_lp
.Lrfl_done:
    LEAVE

# ============================================================================
# FRAME ACCESS: t6 = s0 - offset, in three words for every offset
# ============================================================================
# emit_ea(a0 = frame offset)
emit_ea:
    ENTER
    mv a1, a0
    li a0, 31                   # t6
    call emit_li32
    OUT 0x41F40FB3              # sub t6, s0, t6
    LEAVE

# emit_load_local(a0 = offset): ld a0, 0(t6)
emit_load_local:
    ENTER
    call emit_ea
    OUT 0x000FB503
    LEAVE

# emit_store_local(a0 = offset): sd a0, 0(t6)
emit_store_local:
    ENTER
    call emit_ea
    OUT 0x00AFB023
    LEAVE

# emit_addr_local(a0 = offset): mv a0, t6
emit_addr_local:
    ENTER
    call emit_ea
    OUT 0x000F8513
    LEAVE

# emit_epilogue: mv sp, s0; ld ra, 8(sp); ld s0, 0(sp); addi sp, sp, 16; ret
emit_epilogue:
    ENTER
    OUT 0x00040113
    OUT 0x00813083
    OUT 0x00013403
    OUT 0x01010113
    OUT 0x00008067
    LEAVE

# ============================================================================
# DETERMINISTIC ELF64 EXECUTABLE WRITER
# ============================================================================
write_elf64_output:
    ENTER
    LA s1, elf_hdr_buf
    li t0, 0
    li t1, 15
.Lz_lp:
    slli t2, t0, 3
    add t2, t2, s1
    sd zero, 0(t2)
    addi t0, t0, 1
    blt t0, t1, .Lz_lp
    li t0, 0x464C457F           # magic
    sw t0, 0(s1)
    li t0, 2                    # 64 bit
    sb t0, 4(s1)
    li t0, 1
    sb t0, 5(s1)
    sb t0, 6(s1)
    li t0, 2                    # executable
    sh t0, 16(s1)
    li t0, 243                  # RISC-V
    sh t0, 18(s1)
    li t0, 1
    sw t0, 20(s1)
    li t0, 0x400078
    sd t0, 24(s1)               # entry
    li t0, 64
    sd t0, 32(s1)               # program headers
    li t0, 4                    # double floating calling convention, no compressed forms
    sw t0, 48(s1)
    li t0, 64
    sh t0, 52(s1)
    li t0, 56
    sh t0, 54(s1)
    li t0, 1
    sh t0, 56(s1)
    li t0, 1                    # loadable, read and execute
    sw t0, 64(s1)
    li t0, 5
    sw t0, 68(s1)
    li t0, 0x400000
    sd t0, 80(s1)
    sd t0, 88(s1)
    LDG t0, code_pos
    LDG t1, rodata_pos
    add t0, t0, t1
    addi t0, t0, 120
    sd t0, 96(s1)
    sd t0, 104(s1)
    li t0, 0x1000
    sd t0, 112(s1)

    li a0, -100
    LDG a1, out_path
    li a2, 0x241                # write only, create, truncate
    li a3, 0x1ED
    li a7, SYS_OPENAT
    ecall
    JLT a0, zero, fail_usage
    mv s2, a0
    mv a1, s1
    li a2, 120
    li a7, SYS_WRITE
    ecall
    mv a0, s2
    LDG a1, code_buf
    LDG a2, code_pos
    li a7, SYS_WRITE
    ecall
    LDG a2, rodata_pos
    beqz a2, .Lwe_mode
    mv a0, s2
    LDG a1, rodata_buf
    li a7, SYS_WRITE
    ecall
.Lwe_mode:
    mv a0, s2
    li a1, 0x1ED
    li a7, SYS_FCHMOD
    ecall
    mv a0, s2
    li a7, SYS_CLOSE
    ecall
    LEAVE
