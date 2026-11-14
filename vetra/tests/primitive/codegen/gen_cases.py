#!/usr/bin/env python3
"""gen_cases.py : regenerates codegen/*.vtra and *.hex (run once to (re)create the goldens; the runner needs only sh).

Each golden NAME.hex is the exact expected byte string of the WHOLE user code (everything after the 93-byte runtime
prelude: _start stub + rt_trap) as printed by `--dump-code`, written as annotated lines `HEX BYTES # instruction`.
The bytes are built HERE from the construct table docs/vetra/x86_64/1-seed-contract.md (sections A/B), never captured
from the compiler.  rel32 displacements are computed by the label mechanism below.  Standard library only.
"""
import os, struct

HERE = os.path.dirname(os.path.abspath(__file__))
PRELUDE_LEN = 93
TRAP_OFF = 24          # code offset of rt_trap
cases = []


def le32(v):
    return struct.pack('<i' if v < 0 else '<I', v).hex()


def le64(v):
    return struct.pack('<Q', v & (2**64 - 1)).hex()


def d8(slot):          # disp8 of local slot
    return '%02X' % ((-8 * (1 + slot)) & 0xFF)


def d32(slot):
    return struct.pack('<i', -8 * (1 + slot)).hex().upper()


class Asm:
    """Code buffer; offsets are absolute code-buffer offsets (user code starts at PRELUDE_LEN)."""
    def __init__(self):
        self.lines = []          # (hex, comment)
        self.off = PRELUDE_LEN
        self.labels = {}
        self.fix = []            # (line index, kind, label, end_off)
        self.finals = []

    def b(self, hexstr, comment):
        hexstr = hexstr.replace(' ', '').upper()
        self.lines.append([hexstr, comment])
        self.off += len(hexstr) // 2

    def label(self, name):
        assert name not in self.labels, name
        self.labels[name] = self.off

    def rel(self, opcode, label, comment):
        """opcode bytes + rel32 to `label` (resolved at the end)."""
        opcode = opcode.replace(' ', '').upper()
        idx = len(self.lines)
        self.lines.append([opcode, comment, label])
        self.off += len(opcode) // 2 + 4
        self.fix.append(idx)
        self.lines[idx].append(self.off)   # end offset = base for the displacement

    def done(self):
        out = []
        for i, ln in enumerate(self.lines):
            if len(ln) == 4:
                hx, cm, label, end = ln
                tgt = self.labels[label] if isinstance(label, str) else label
                out.append((hx + le32(tgt - end).upper(), cm + ' (-> %s)' % label))
            else:
                out.append((ln[0], ln[1]))
        return out

    # ---- construct fragments (seed contract table A/B)
    def pro(self, slots):
        self.b('55', 'push rbp')
        self.b('4889E5', 'mov rbp, rsp')
        self.b('4881EC' + le32(((8 * slots) + 15) // 16 * 16).upper(), 'sub rsp, %d' % (((8 * slots) + 15) // 16 * 16))

    SPILL = [('487D', 'rdi'), ('4875', 'rsi'), ('4855', 'rdx'), ('484D', 'rcx'), ('4C45', 'r8'), ('4C4D', 'r9')]

    def spill(self, i, slot):
        pre, reg = self.SPILL[i]
        self.b('%s%s%s' % (pre[:2], '89', pre[2:]) + (d8(slot) if slot <= 15 else ''), 'mov [rbp%d], %s' % (-8 * (1 + slot), reg)) if slot <= 15 else \
            self.b('%s89%s' % (pre[:2], '%02X' % (int(pre[2:], 16) + 0x40)) + d32(slot), 'mov [rbp%d], %s' % (-8 * (1 + slot), reg))

    def narrow(self, ty):
        if ty == 'uint8':
            self.b('0FB6C0', 'movzx eax, al   (narrow to uint8)')
        elif ty == 'bool':
            self.b('4885C0', 'test rax, rax   (narrow to bool)')
            self.b('0F95C0 0FB6C0', 'setne al ; movzx eax, al')

    def spill_typed(self, i, slot, ty):
        self.spill(i, slot)
        if ty in ('uint8', 'bool'):
            self.loadl(slot); self.narrow(ty); self.storel(slot)

    def loadl(self, s):
        self.b('488B45' + d8(s) if s <= 15 else '488B85' + d32(s), 'mov rax, [rbp%d]' % (-8 * (1 + s)))

    def storel(self, s):
        self.b('488945' + d8(s) if s <= 15 else '488985' + d32(s), 'mov [rbp%d], rax' % (-8 * (1 + s)))

    def leal(self, s):
        self.b('488D45' + d8(s) if s <= 15 else '488D85' + d32(s), 'lea rax, [rbp%d]' % (-8 * (1 + s)))

    def imm(self, v):
        v &= 2**64 - 1
        if v < 2**32:
            self.b('B8' + le32(v).upper(), 'mov eax, %d' % v)
        elif v >= 2**64 - 2**31:
            self.b('48C7C0' + struct.pack('<I', v & 0xFFFFFFFF).hex().upper(), 'mov rax, %d' % (v - 2**64))
        else:
            self.b('48B8' + le64(v).upper(), 'mov rax, 0x%X' % v)

    def push(self): self.b('50', 'push rax')
    def pop(self): self.b('58', 'pop rax')
    def movrbx(self): self.b('4889C3', 'mov rbx, rax')
    def epi(self): self.b('C9C3', 'leave ; ret')
    def retjmp(self, label='epi'): self.rel('E9', label, 'jmp epilogue')
    def test(self): self.b('4885C0', 'test rax, rax')

    def binop(self, left, right, op):
        """left, push, right, mov rbx,rax, pop rax, op bytes."""
        left()
        self.push()
        right()
        self.movrbx()
        self.pop()
        op()

    def ret_epilogue(self):
        self.label('epi')
        self.epi()


def write_case(name, src, asm):
    with open(os.path.join(HERE, name + '.vtra'), 'w') as f:
        f.write(src)
    with open(os.path.join(HERE, name + '.hex'), 'w') as f:
        for hx, cm in asm.done():
            f.write('%-40s # %s\n' % (hx, cm))


def case(name, src):
    def deco(fn):
        cases.append((name, src, fn))
        return fn
    return deco


# --------------------------------------------------------------------------------------------- literals
def lit(name, text, v):
    src = '$fn:"main"() -> int64 { $ret %s; }\n' % text
    def build():
        a = Asm(); a.pro(0); a.imm(v); a.retjmp(); a.ret_epilogue(); return a
    cases.append((name, src, build))

lit('lit-zero', '0', 0)
lit('lit-42', '42', 42)
lit('lit-u32-max', '0xFFFFFFFF', 0xFFFFFFFF)
lit('lit-2pow31', '2147483648', 0x80000000)
lit('lit-2pow32', '4294967296', 0x100000000)
lit('lit-all-ones-wraps-to-simm32', '0xFFFFFFFFFFFFFFFF', 2**64 - 1)
lit('lit-int64-min-simm32-edge', '0xFFFFFFFF80000000', 0xFFFFFFFF80000000)
lit('lit-just-below-simm32', '0xFFFFFFFF7FFFFFFF', 0xFFFFFFFF7FFFFFFF)
lit('lit-int64-max', '0x7FFFFFFFFFFFFFFF', 0x7FFFFFFFFFFFFFFF)
lit('lit-binary-and-underscore', '0b1010_1010', 0xAA)

@case('lit-true-false', '$fn:"main"() -> int64 { $var: bool t <- true; $var: bool f <- false; $ret t; }\n')
def _():
    a = Asm(); a.pro(2)
    a.imm(1); a.narrow('bool'); a.storel(0); a.imm(0); a.narrow('bool'); a.storel(1); a.loadl(0); a.retjmp(); a.ret_epilogue(); return a

@case('unary-neg-literal', '$fn:"main"() -> int64 { $ret -5; }\n')
def _():
    a = Asm(); a.pro(0); a.imm(5); a.b('48F7D8', 'neg rax'); a.retjmp(); a.ret_epilogue(); return a

# --------------------------------------------------------------------------------------------- binary operators
def binary(name, ty, expr, opfn):
    src = '$fn:"main"(%s a, %s b) -> int64 { $ret %s; }\n' % (ty, ty, expr)
    def build():
        a = Asm(); a.pro(2); a.spill_typed(0, 0, ty); a.spill_typed(1, 1, ty)
        a.binop(lambda: a.loadl(0), lambda: a.loadl(1), lambda: opfn(a))
        a.retjmp(); a.ret_epilogue(); return a
    cases.append((name, src, build))

def setcc(code, nm):
    return lambda a: (a.b('4839D8', 'cmp rax, rbx'), a.b('0F%02XC0 0FB6C0' % (0x90 + code), 'set%s al ; movzx eax, al' % nm))

binary('op-add', 'int64', 'a + b', lambda a: a.b('4801D8', 'add rax, rbx'))
binary('op-sub', 'int64', 'a - b', lambda a: a.b('4829D8', 'sub rax, rbx'))
binary('op-mul', 'int64', 'a * b', lambda a: a.b('480FAFC3', 'imul rax, rbx'))
binary('op-and', 'int64', 'a & b', lambda a: a.b('4821D8', 'and rax, rbx'))
binary('op-or', 'int64', 'a | b', lambda a: a.b('4809D8', 'or rax, rbx'))
binary('op-xor', 'int64', 'a ^ b', lambda a: a.b('4831D8', 'xor rax, rbx'))
binary('op-shl', 'int64', 'a <&s b', lambda a: (a.b('4889D9', 'mov rcx, rbx'), a.b('48D3E0', 'shl rax, cl')))
binary('op-sar-int64', 'int64', 'a >&s b', lambda a: (a.b('4889D9', 'mov rcx, rbx'), a.b('48D3F8', 'sar rax, cl')))
binary('op-shr-uint64', 'uint64', 'a >&s b', lambda a: (a.b('4889D9', 'mov rcx, rbx'), a.b('48D3E8', 'shr rax, cl')))
binary('op-shr-uint8', 'uint8', 'a >&s b', lambda a: (a.b('4889D9', 'mov rcx, rbx'), a.b('48D3E8', 'shr rax, cl')))
binary('op-eq', 'int64', 'a == b', setcc(4, 'e'))
binary('op-ne', 'int64', 'a != b', setcc(5, 'ne'))
binary('op-lt-signed', 'int64', 'a < b', setcc(0xC, 'l'))
binary('op-le-signed', 'int64', 'a <= b', setcc(0xE, 'le'))
binary('op-gt-signed', 'int64', 'a > b', setcc(0xF, 'g'))
binary('op-ge-signed', 'int64', 'a >= b', setcc(0xD, 'ge'))
binary('op-lt-unsigned', 'uint64', 'a < b', setcc(2, 'b'))
binary('op-le-unsigned', 'uint64', 'a <= b', setcc(6, 'be'))
binary('op-gt-unsigned', 'uint64', 'a > b', setcc(7, 'a'))
binary('op-ge-unsigned', 'uint64', 'a >= b', setcc(3, 'ae'))
binary('op-lt-ptr-unsigned', 'ptr', 'a < b', setcc(2, 'b'))
binary('op-eq-bool', 'bool', 'a == b', setcc(4, 'e'))


def divblock(a, signed, trap_disp_fn=None):
    """the floor-division block of the design (signed) / zero-check + div (unsigned); a = Asm positioned at its start"""
    def trap(site_opcode_end_off):
        return le32(TRAP_OFF - site_opcode_end_off).upper()
    if signed:
        s = a.off
        a.b('4885DB', 'test rbx, rbx')
        a.b('0F84' + trap(s + 3 + 6), 'jz rt_trap')
        a.b('4883FBFF', 'cmp rbx, -1')
        a.b('7513', 'jne .go (+19)')
        a.b('48B90000000000000080', 'mov rcx, 0x8000000000000000')
        a.b('4839C8', 'cmp rax, rcx')
        a.b('0F84' + trap(s + 3 + 6 + 4 + 2 + 10 + 3 + 6), 'je rt_trap')
        a.b('4899 48F7FB', '.go: cqo ; idiv rbx')
        a.b('4885D2', 'test rdx, rdx')
        a.b('740E', 'jz .done (+14)')
        a.b('4889D1', 'mov rcx, rdx')
        a.b('4831D9', 'xor rcx, rbx')
        a.b('7906', 'jns .done (+6)')
        a.b('48FFC8', 'dec rax')
        a.b('4801DA', 'add rdx, rbx')
    else:
        s = a.off
        a.b('4885DB', 'test rbx, rbx')
        a.b('0F84' + trap(s + 3 + 6), 'jz rt_trap')
        a.b('31D2', 'xor edx, edx')
        a.b('48F7F3', 'div rbx')

binary('op-floordiv-signed', 'int64', 'a // b', lambda a: divblock(a, True))
binary('op-mod-signed', 'int64', 'a % b', lambda a: (divblock(a, True), a.b('4889D0', 'mov rax, rdx')))
binary('op-floordiv-unsigned', 'uint64', 'a // b', lambda a: divblock(a, False))
binary('op-mod-unsigned', 'uint64', 'a % b', lambda a: (divblock(a, False), a.b('4889D0', 'mov rax, rdx')))

@case('op-andand', '$fn:"main"(int64 a, int64 b) -> int64 { $ret a && b; }\n')
def _():
    a = Asm(); a.pro(2); a.spill(0, 0); a.spill(1, 1)
    a.loadl(0); a.test(); a.rel('0F84', 'end', 'jz end'); a.loadl(1); a.test(); a.b('0F95C0 0FB6C0', 'setne al ; movzx eax, al')
    a.label('end'); a.retjmp(); a.ret_epilogue(); return a

@case('op-oror', '$fn:"main"(int64 a, int64 b) -> int64 { $ret a || b; }\n')
def _():
    a = Asm(); a.pro(2); a.spill(0, 0); a.spill(1, 1)
    a.loadl(0); a.test(); a.rel('0F84', 'rhs', 'jz rhs'); a.b('B801000000', 'mov eax, 1'); a.rel('E9', 'end', 'jmp end')
    a.label('rhs'); a.loadl(1); a.test(); a.b('0F95C0 0FB6C0', 'setne al ; movzx eax, al')
    a.label('end'); a.retjmp(); a.ret_epilogue(); return a

@case('op-precedence-mix', '$fn:"main"(int64 a, int64 b) -> int64 { $ret a + b * 2; }\n')
def _():
    a = Asm(); a.pro(2); a.spill(0, 0); a.spill(1, 1)
    a.loadl(0); a.push()
    a.loadl(1); a.push(); a.imm(2); a.movrbx(); a.pop(); a.b('480FAFC3', 'imul rax, rbx')
    a.movrbx(); a.pop(); a.b('4801D8', 'add rax, rbx')
    a.retjmp(); a.ret_epilogue(); return a

@case('op-left-assoc-sub', '$fn:"main"(int64 a, int64 b, int64 c) -> int64 { $ret a - b - c; }\n')
def _():
    a = Asm(); a.pro(3); a.spill(0, 0); a.spill(1, 1); a.spill(2, 2)
    a.loadl(0); a.push(); a.loadl(1); a.movrbx(); a.pop(); a.b('4829D8', 'sub rax, rbx')
    a.push(); a.loadl(2); a.movrbx(); a.pop(); a.b('4829D8', 'sub rax, rbx')
    a.retjmp(); a.ret_epilogue(); return a

# --------------------------------------------------------------------------------------------- unary
@case('unary-neg', '$fn:"main"(int64 a) -> int64 { $ret -a; }\n')
def _():
    a = Asm(); a.pro(1); a.spill(0, 0); a.loadl(0); a.b('48F7D8', 'neg rax'); a.retjmp(); a.ret_epilogue(); return a

@case('unary-not', '$fn:"main"(int64 a) -> int64 { $ret ~a; }\n')
def _():
    a = Asm(); a.pro(1); a.spill(0, 0); a.loadl(0); a.b('48F7D0', 'not rax'); a.retjmp(); a.ret_epilogue(); return a

@case('unary-bang', '$fn:"main"(int64 a) -> int64 { $ret !a; }\n')
def _():
    a = Asm(); a.pro(1); a.spill(0, 0); a.loadl(0); a.test(); a.b('0F94C0 0FB6C0', 'sete al ; movzx eax, al'); a.retjmp(); a.ret_epilogue(); return a

# --------------------------------------------------------------------------------------------- locals, frame, params
@case('local-var-assign', '$fn:"main"() -> int64 { $var: int64 x <- 7; x <- x + 1; $ret x; }\n')
def _():
    a = Asm(); a.pro(1)
    a.imm(7); a.storel(0)
    a.loadl(0); a.push(); a.imm(1); a.movrbx(); a.pop(); a.b('4801D8', 'add rax, rbx'); a.storel(0)
    a.loadl(0); a.retjmp(); a.ret_epilogue(); return a

@case('six-params-spill', '$fn:"main"(int64 a, int64 b, int64 c, int64 d, int64 e, int64 f) -> int64 { $ret f; }\n')
def _():
    a = Asm(); a.pro(6)
    for i in range(6):
        a.spill(i, i)
    a.loadl(5); a.retjmp(); a.ret_epilogue(); return a

_src17 = '$fn:"main"() -> int64 {\n' + ''.join('    $var: int64 v%d <- %d;\n' % (i, i + 1) for i in range(17)) + '    $ret v16;\n}\n'
@case('slots-17-disp32', _src17)
def _():
    a = Asm(); a.pro(17)
    for i in range(17):
        a.imm(i + 1); a.storel(i)
    a.loadl(16); a.retjmp(); a.ret_epilogue(); return a

_src9p = '$fn:"main"(int64 a) -> int64 {\n' + ''.join('    $var: int64 v%d <- %d;\n' % (i, i + 1) for i in range(8)) + '    $ret a;\n}\n'
@case('frame-9-slots-rounds-to-80', _src9p)
def _():
    a = Asm(); a.pro(9); a.spill(0, 0)
    for i in range(8):
        a.imm(i + 1); a.storel(i + 1)
    a.loadl(0); a.retjmp(); a.ret_epilogue(); return a

@case('ret-void-fn', '$fn:"f"(int64 x) -> void { $if (x) { $ret; } }\n$fn:"main"() -> int64 { f(1); $ret 0; }\n')
def _():
    a = Asm(); a.pro(1); a.spill(0, 0)
    a.loadl(0); a.test(); a.rel('0F84', 'f_after', 'jz after-if'); a.retjmp('f_epi'); a.label('f_after')
    a.label('f_epi'); a.epi()
    a.pro(0); a.imm(1); a.b('4889C7', '') if False else None
    return a

# fix the case above properly below (function-level labels need their own namespace)
cases.pop()

@case('ret-void-fn', '$fn:"f"(int64 x) -> void { $if (x) { $ret; } }\n$fn:"main"() -> int64 { f(1); $ret 0; }\n')
def _():
    a = Asm()
    f = a.off
    a.pro(1); a.spill(0, 0)
    a.loadl(0); a.test(); a.rel('0F84', 'f_after', 'jz after-if'); a.rel('E9', 'f_epi', 'jmp epilogue ($ret;)'); a.label('f_after')
    a.label('f_epi'); a.b('31C0', 'xor eax, eax   (void functions return 0)'); a.epi()
    a.pro(0)
    a.imm(1); a.push(); a.b('5F', 'pop rdi'); a.rel('E8', f, 'call f')
    a.imm(0); a.rel('E9', 'm_epi', 'jmp epilogue'); a.label('m_epi'); a.epi(); return a

# --------------------------------------------------------------------------------------------- struct fields
_st = '$struct: P { int64 x; int64 y; int64 z; }\n'
@case('struct-field-rw', _st + '$fn:"main"(P p) -> int64 { p.z <- p.y + 1; $ret p.x; }\n')
def _():
    a = Asm(); a.pro(1); a.spill(0, 0)
    a.loadl(0); a.b('488B4008', 'mov rax, [rax+8]'); a.push(); a.imm(1); a.movrbx(); a.pop(); a.b('4801D8', 'add rax, rbx')
    a.b('4889C1', 'mov rcx, rax'); a.loadl(0); a.b('48894810', 'mov [rax+16], rcx')
    a.loadl(0); a.b('488B4000', 'mov rax, [rax+0]'); a.retjmp(); a.ret_epilogue(); return a

_st32 = '$struct: Big {\n' + ''.join('    int64 f%d;\n' % i for i in range(20)) + '}\n'
@case('struct-field-disp32', _st32 + '$fn:"main"(Big p) -> int64 { p.f19 <- 1; $ret p.f16; }\n')
def _():
    a = Asm(); a.pro(1); a.spill(0, 0)
    a.imm(1); a.b('4889C1', 'mov rcx, rax'); a.loadl(0); a.b('48 8988 98000000'.replace(' ', ''), 'mov [rax+152], rcx')
    a.loadl(0); a.b('488B80 80000000'.replace(' ', ''), 'mov rax, [rax+128]'); a.retjmp(); a.ret_epilogue(); return a

# --------------------------------------------------------------------------------------------- control flow
@case('if-no-else', '$fn:"main"(int64 a) -> int64 { $if (a) { $ret 1; } $ret 2; }\n')
def _():
    a = Asm(); a.pro(1); a.spill(0, 0)
    a.loadl(0); a.test(); a.rel('0F84', 'l1', 'jz l1'); a.imm(1); a.retjmp(); a.label('l1'); a.imm(2); a.retjmp(); a.ret_epilogue(); return a

@case('if-else', '$fn:"main"(int64 a) -> int64 { $if (a) { $ret 1; } $else { $ret 2; } $ret 3; }\n')
def _():
    a = Asm(); a.pro(1); a.spill(0, 0)
    a.loadl(0); a.test(); a.rel('0F84', 'lelse', 'jz else'); a.imm(1); a.retjmp(); a.rel('E9', 'lend', 'jmp end-if')
    a.label('lelse'); a.imm(2); a.retjmp(); a.label('lend'); a.imm(3); a.retjmp(); a.ret_epilogue(); return a

@case('else-if-chain', '$fn:"main"(int64 a) -> int64 {\n    $if (a == 0) { $ret 10; }\n    $else $if (a == 1) { $ret 11; }\n    $else { $ret 12; }\n    $ret 0;\n}\n')
def _():
    a = Asm(); a.pro(1); a.spill(0, 0)
    a.binop(lambda: a.loadl(0), lambda: a.imm(0), lambda: setcc(4, 'e')(a))
    a.test(); a.rel('0F84', 'else1', 'jz else1'); a.imm(10); a.retjmp(); a.rel('E9', 'end1', 'jmp end1')
    a.label('else1')
    a.binop(lambda: a.loadl(0), lambda: a.imm(1), lambda: setcc(4, 'e')(a))
    a.test(); a.rel('0F84', 'else2', 'jz else2'); a.imm(11); a.retjmp(); a.rel('E9', 'end2', 'jmp end2')
    a.label('else2'); a.imm(12); a.retjmp()
    a.label('end2'); a.label('end1'); a.imm(0); a.retjmp(); a.ret_epilogue(); return a

@case('while-loop', '$fn:"main"(int64 n) -> int64 { $while (n > 0) { n <- n - 1; } $ret n; }\n')
def _():
    a = Asm(); a.pro(1); a.spill(0, 0)
    a.label('head')
    a.binop(lambda: a.loadl(0), lambda: a.imm(0), lambda: setcc(0xF, 'g')(a))
    a.test(); a.rel('0F84', 'exit', 'jz exit')
    a.binop(lambda: a.loadl(0), lambda: a.imm(1), lambda: a.b('4829D8', 'sub rax, rbx')); a.storel(0)
    a.rel('E9', 'head', 'jmp head')
    a.label('exit'); a.loadl(0); a.retjmp(); a.ret_epilogue(); return a

@case('while-break-continue', '$fn:"main"(int64 n) -> int64 {\n    $while (1) {\n        $if (n == 0) { $break; }\n        n <- n - 1;\n        $continue;\n    }\n    $ret n;\n}\n')
def _():
    a = Asm(); a.pro(1); a.spill(0, 0)
    a.label('head'); a.imm(1); a.test(); a.rel('0F84', 'exit', 'jz exit')
    a.binop(lambda: a.loadl(0), lambda: a.imm(0), lambda: setcc(4, 'e')(a))
    a.test(); a.rel('0F84', 'noif', 'jz after-if'); a.rel('E9', 'exit', 'jmp exit ($break)'); a.label('noif')
    a.binop(lambda: a.loadl(0), lambda: a.imm(1), lambda: a.b('4829D8', 'sub rax, rbx')); a.storel(0)
    a.rel('E9', 'head', 'jmp head ($continue)')
    a.rel('E9', 'head', 'jmp head (loop back edge)')
    a.label('exit'); a.loadl(0); a.retjmp(); a.ret_epilogue(); return a

@case('break-chain-two', '$fn:"main"() -> int64 {\n    $while (1) {\n        $break;\n        $break;\n    }\n    $ret 0;\n}\n')
def _():
    a = Asm(); a.pro(0)
    a.label('head'); a.imm(1); a.test(); a.rel('0F84', 'exit', 'jz exit')
    a.rel('E9', 'exit', 'jmp exit ($break 1)'); a.rel('E9', 'exit', 'jmp exit ($break 2)'); a.rel('E9', 'head', 'jmp head (back edge)')
    a.label('exit'); a.imm(0); a.retjmp(); a.ret_epilogue(); return a

@case('nested-while-break-inner', '$fn:"main"() -> int64 {\n    $while (1) {\n        $while (1) { $break; }\n        $break;\n    }\n    $ret 0;\n}\n')
def _():
    a = Asm(); a.pro(0)
    a.label('h1'); a.imm(1); a.test(); a.rel('0F84', 'x1', 'jz x1')
    a.label('h2'); a.imm(1); a.test(); a.rel('0F84', 'x2', 'jz x2')
    a.rel('E9', 'x2', 'jmp x2 (inner $break)'); a.rel('E9', 'h2', 'jmp h2 (inner back edge)')
    a.label('x2'); a.rel('E9', 'x1', 'jmp x1 (outer $break)'); a.rel('E9', 'h1', 'jmp h1 (outer back edge)')
    a.label('x1'); a.imm(0); a.retjmp(); a.ret_epilogue(); return a

# --------------------------------------------------------------------------------------------- calls
@case('call-no-args', '$fn:"f"() -> int64 { $ret 7; }\n$fn:"main"() -> int64 { $ret f(); }\n')
def _():
    a = Asm(); f = a.off
    a.pro(0); a.imm(7); a.retjmp('f_epi'); a.label('f_epi'); a.epi()
    a.pro(0); a.rel('E8', f, 'call f'); a.retjmp('m_epi'); a.label('m_epi'); a.epi(); return a

@case('call-three-args', '$fn:"f"(int64 a, int64 b, int64 c) -> int64 { $ret c; }\n$fn:"main"() -> int64 { $ret f(1, 2, 3); }\n')
def _():
    a = Asm(); f = a.off
    a.pro(3); a.spill(0, 0); a.spill(1, 1); a.spill(2, 2); a.loadl(2); a.retjmp('f_epi'); a.label('f_epi'); a.epi()
    a.pro(0)
    a.imm(1); a.push(); a.imm(2); a.push(); a.imm(3); a.push()
    a.b('5A', 'pop rdx'); a.b('5E', 'pop rsi'); a.b('5F', 'pop rdi'); a.rel('E8', f, 'call f')
    a.retjmp('m_epi'); a.label('m_epi'); a.epi(); return a

@case('call-six-args', '$fn:"f"(int64 a, int64 b, int64 c, int64 d, int64 e, int64 g) -> int64 { $ret g; }\n$fn:"main"() -> int64 { $ret f(1, 2, 3, 4, 5, 6); }\n')
def _():
    a = Asm(); f = a.off
    a.pro(6)
    for i in range(6):
        a.spill(i, i)
    a.loadl(5); a.retjmp('f_epi'); a.label('f_epi'); a.epi()
    a.pro(0)
    for v in range(1, 7):
        a.imm(v); a.push()
    a.b('4159', 'pop r9'); a.b('4158', 'pop r8'); a.b('59', 'pop rcx'); a.b('5A', 'pop rdx'); a.b('5E', 'pop rsi'); a.b('5F', 'pop rdi')
    a.rel('E8', f, 'call f'); a.retjmp('m_epi'); a.label('m_epi'); a.epi(); return a

_pad = '$fn:"f"(int64 a) -> int64 { $ret a; }\n'
@case('call-alignment-pad-odd', _pad + '$fn:"main"() -> int64 { $ret 1 + f(2); }\n')
def _():
    a = Asm(); f = a.off
    a.pro(1); a.spill(0, 0); a.loadl(0); a.retjmp('f_epi'); a.label('f_epi'); a.epi()
    a.pro(0); a.imm(1); a.push()
    a.imm(2); a.push(); a.b('5F', 'pop rdi'); a.b('4883EC08', 'sub rsp, 8 (alignment pad: depth is odd)')
    a.rel('E8', f, 'call f'); a.b('4883C408', 'add rsp, 8')
    a.movrbx(); a.pop(); a.b('4801D8', 'add rax, rbx'); a.retjmp('m_epi'); a.label('m_epi'); a.epi(); return a

@case('call-alignment-no-pad-even', _pad + '$fn:"main"() -> int64 { $ret 1 + (2 + f(3)); }\n')
def _():
    a = Asm(); f = a.off
    a.pro(1); a.spill(0, 0); a.loadl(0); a.retjmp('f_epi'); a.label('f_epi'); a.epi()
    a.pro(0); a.imm(1); a.push(); a.imm(2); a.push()
    a.imm(3); a.push(); a.b('5F', 'pop rdi'); a.rel('E8', f, 'call f (depth 2: no pad)')
    a.movrbx(); a.pop(); a.b('4801D8', 'add rax, rbx')
    a.movrbx(); a.pop(); a.b('4801D8', 'add rax, rbx'); a.retjmp('m_epi'); a.label('m_epi'); a.epi(); return a

@case('call-nested-in-args', _pad + '$fn:"g"(int64 a, int64 b) -> int64 { $ret b; }\n$fn:"main"() -> int64 { $ret g(1, f(2)); }\n')
def _():
    a = Asm(); f = a.off
    a.pro(1); a.spill(0, 0); a.loadl(0); a.retjmp('f_epi'); a.label('f_epi'); a.epi()
    g = a.off
    a.pro(2); a.spill(0, 0); a.spill(1, 1); a.loadl(1); a.retjmp('g_epi'); a.label('g_epi'); a.epi()
    a.pro(0)
    a.imm(1); a.push()                      # depth 1
    a.imm(2); a.push(); a.b('5F', 'pop rdi'); a.b('4883EC08', 'sub rsp, 8 (pad: depth 1)')
    a.rel('E8', f, 'call f'); a.b('4883C408', 'add rsp, 8'); a.push()
    a.b('5E', 'pop rsi'); a.b('5F', 'pop rdi'); a.rel('E8', g, 'call g (depth 0)')
    a.retjmp('m_epi'); a.label('m_epi'); a.epi(); return a

@case('call-forward', '$fn:"main"() -> int64 { $ret later(5); }\n$fn:"later"(int64 a) -> int64 { $ret a; }\n')
def _():
    a = Asm()
    a.pro(0); a.imm(5); a.push(); a.b('5F', 'pop rdi'); a.rel('E8', 'later', 'call later (forward, patched at its definition)')
    a.retjmp('m_epi'); a.label('m_epi'); a.epi()
    a.label('later'); a.pro(1); a.spill(0, 0); a.loadl(0); a.retjmp('l_epi'); a.label('l_epi'); a.epi(); return a

@case('call-recursive', '$fn:"main"(int64 n) -> int64 { $if (n == 0) { $ret 0; } $ret main(n - 1); }\n')
def _():
    a = Asm(); m = a.off
    a.pro(1); a.spill(0, 0)
    a.binop(lambda: a.loadl(0), lambda: a.imm(0), lambda: setcc(4, 'e')(a))
    a.test(); a.rel('0F84', 'l1', 'jz l1'); a.imm(0); a.retjmp(); a.label('l1')
    a.binop(lambda: a.loadl(0), lambda: a.imm(1), lambda: a.b('4829D8', 'sub rax, rbx')); a.push(); a.b('5F', 'pop rdi')
    a.rel('E8', m, 'call main (self)'); a.retjmp(); a.ret_epilogue(); return a

@case('expr-stmt-call', '$fn:"f"() -> int64 { $ret 1; }\n$fn:"main"() -> int64 { f(); $ret 0; }\n')
def _():
    a = Asm(); f = a.off
    a.pro(0); a.imm(1); a.retjmp('f_epi'); a.label('f_epi'); a.epi()
    a.pro(0); a.rel('E8', f, 'call f'); a.imm(0); a.retjmp('m_epi'); a.label('m_epi'); a.epi(); return a

# --------------------------------------------------------------------------------------------- intrinsics
@case('intr-load-u8', '$fn:"main"(ptr p) -> int64 { $ret load_u8(p); }\n')
def _():
    a = Asm(); a.pro(1); a.spill(0, 0); a.loadl(0); a.b('0FB600', 'movzx eax, byte ptr [rax]'); a.retjmp(); a.ret_epilogue(); return a

@case('intr-load-i64', '$fn:"main"(ptr p) -> int64 { $ret load_i64(p); }\n')
def _():
    a = Asm(); a.pro(1); a.spill(0, 0); a.loadl(0); a.b('488B00', 'mov rax, [rax]'); a.retjmp(); a.ret_epilogue(); return a

@case('intr-store-u8', '$fn:"main"(ptr p, int64 v) -> int64 { store_u8(p, v); $ret 0; }\n')
def _():
    a = Asm(); a.pro(2); a.spill(0, 0); a.spill(1, 1)
    a.loadl(0); a.push(); a.loadl(1); a.b('4889C2', 'mov rdx, rax'); a.pop(); a.b('8810', 'mov [rax], dl')
    a.imm(0); a.retjmp(); a.ret_epilogue(); return a

@case('intr-store-i64', '$fn:"main"(ptr p, int64 v) -> int64 { store_i64(p, v); $ret 0; }\n')
def _():
    a = Asm(); a.pro(2); a.spill(0, 0); a.spill(1, 1)
    a.loadl(0); a.push(); a.loadl(1); a.b('4889C2', 'mov rdx, rax'); a.pop(); a.b('488910', 'mov [rax], rdx')
    a.imm(0); a.retjmp(); a.ret_epilogue(); return a

@case('intr-addr-of', '$fn:"main"(int64 a, int64 b) -> int64 { $var: ptr p <- addr_of(b); $ret 0; }\n')
def _():
    a = Asm(); a.pro(3); a.spill(0, 0); a.spill(1, 1)
    a.leal(1); a.storel(2); a.imm(0); a.retjmp(); a.ret_epilogue(); return a

def sysprog(name, call, argvals, syscall_bytes, comment, pre=None):
    src = '$fn:"main"() -> int64 { $ret %s; }\n' % call
    def build():
        a = Asm(); a.pro(0)
        for v in argvals:
            a.imm(v); a.push()
        for r in ['5F', '5E', '5A'][:len(argvals)][::-1]:
            pass
        regs = [('5F', 'pop rdi'), ('5E', 'pop rsi'), ('5A', 'pop rdx')]
        for i in range(len(argvals) - 1, -1, -1):
            a.b(regs[i][0], regs[i][1])
        if pre:
            for hx, cm in pre:
                a.b(hx, cm)
        for hx, cm in syscall_bytes:
            a.b(hx, cm)
        a.retjmp(); a.ret_epilogue(); return a
    cases.append((name, src, build))

sysprog('sys-read', '$sys_read(3, 4, 5)', [3, 4, 5], [('B800000000', 'mov eax, 0'), ('0F05', 'syscall')], '')
sysprog('sys-write', '$sys_write(1, 4, 5)', [1, 4, 5], [('B801000000', 'mov eax, 1'), ('0F05', 'syscall')], '')
sysprog('sys-close', '$sys_close(3)', [3], [('B803000000', 'mov eax, 3'), ('0F05', 'syscall')], '')
sysprog('sys-exit', '$sys_exit(7)', [7], [('B8E7000000', 'mov eax, 231'), ('0F05', 'syscall')], '')
sysprog('sys-open', '$sys_open(1, 2, 3)', [1, 2, 3],
        [('48C7C79CFFFFFF', 'mov rdi, -100'), ('B801010000', 'mov eax, 257'), ('0F05', 'syscall')], '',
        pre=[('4989D2', 'mov r10, rdx'), ('4889F2', 'mov rdx, rsi'), ('4889FE', 'mov rsi, rdi')])
sysprog('sys-mmap', '$sys_mmap(4096)', [4096],
        [('B809000000', 'mov eax, 9'), ('31FF', 'xor edi, edi'), ('BA03000000', 'mov edx, 3'), ('41BA22000000', 'mov r10d, 0x22'),
         ('49C7C0FFFFFFFF', 'mov r8, -1'), ('4531C9', 'xor r9d, r9d'), ('0F05', 'syscall')], '',
        pre=[('4889FE', 'mov rsi, rdi')])

# --------------------------------------------------------------------------------------------- string / buf addresses
def layout(user_len, rodata_len):
    text = PRELUDE_LEN + user_len
    rodata_off = (176 + text + 15) & ~15
    seg1 = (rodata_off + rodata_len + 15) & ~15
    rodata_vaddr = 0x400000 + rodata_off
    bss_vaddr = ((0x400000 + seg1 + 0xFFF) & ~0xFFF) + (seg1 & 0xFFF)
    return rodata_vaddr, bss_vaddr

# NOTE: function-name literals ($fn:"main") are given back to the data region (D15), so the first program string literal
# starts at data offset 0.
def strprog(name, src, body, rodata_len, strs):
    def build():
        # two-pass: user length is independent of the address value (always movabs), so build once with placeholder
        a = Asm(); body(a, lambda off: 0); n = a.off - PRELUDE_LEN
        rv, bv = layout(n, rodata_len)
        b = Asm(); body(b, lambda off: (rv + off) if off < 10**6 else (bv + (off - 10**6))); return b
    cases.append((name, src, build))

@case('string-literal-address', '$fn:"main"() -> int64 { $var: ptr s <- "abc"; $ret 0; }\n')
def _():
    def b():
        pass
    a = Asm(); a.pro(1)
    # placeholder: patched in resolve below
    a.b('48B8' + le64(0), 'mov rax, <rodata vaddr + 0>  [FIX_RODATA]')
    a.storel(0); a.imm(0); a.retjmp(); a.ret_epilogue()
    n = a.off - PRELUDE_LEN
    rv, bv = layout(n, 4)
    a.lines[3][0] = '48B8' + le64(rv + 0).upper()
    return a

@case('string-two-literals', '$fn:"main"() -> int64 { $var: ptr s <- "abc"; s <- "de"; $ret 0; }\n')
def _():
    a = Asm(); a.pro(1)
    a.b('48B8' + le64(0), 'mov rax, <rodata vaddr + 0> [FIX_RODATA]'); a.storel(0)
    a.b('48B8' + le64(0), 'mov rax, <rodata vaddr + 4> [FIX_RODATA]'); a.storel(0)
    a.imm(0); a.retjmp(); a.ret_epilogue()
    n = a.off - PRELUDE_LEN
    rv, bv = layout(n, 4 + 3)
    a.lines[3][0] = '48B8' + le64(rv + 0).upper()
    a.lines[5][0] = '48B8' + le64(rv + 4).upper()
    return a

@case('buf-address', '$buf[uint8:10] b1;\n$buf[uint8:5] b2;\n$fn:"main"() -> int64 { $var: ptr p <- b1; p <- b2; $ret 0; }\n')
def _():
    a = Asm(); a.pro(1)
    a.b('48B8' + le64(0), 'mov rax, <bss vaddr + 0> [FIX_BSS]'); a.storel(0)
    a.b('48B8' + le64(0), 'mov rax, <bss vaddr + 16> [FIX_BSS]'); a.storel(0)
    a.imm(0); a.retjmp(); a.ret_epilogue()
    n = a.off - PRELUDE_LEN
    rv, bv = layout(n, 0)
    a.lines[3][0] = '48B8' + le64(bv + 0).upper()
    a.lines[5][0] = '48B8' + le64(bv + 16).upper()
    return a

@case('buf-large-offset-align16', '$buf[uint8:1] a;\n$buf[uint8:17] b;\n$buf[uint8:1] c;\n$fn:"main"() -> int64 { $var: ptr p <- c; $ret 0; }\n')
def _():
    a = Asm(); a.pro(1)
    a.b('48B8' + le64(0), 'mov rax, <bss vaddr + 48> [FIX_BSS]'); a.storel(0)
    a.imm(0); a.retjmp(); a.ret_epilogue()
    n = a.off - PRELUDE_LEN
    rv, bv = layout(n, 0)
    a.lines[3][0] = '48B8' + le64(bv + 48).upper()
    return a

# --------------------------------------------------------------------------------------------- composite shapes
@case('compose-hash-loop', '''$fn:"hash"(ptr buf, int64 n) -> int64 {
    $var: int64 h <- 5;
    $var: int64 i <- 0;
    $while (i < n) {
        h <- (h ^ load_u8(buf + i)) * 3;
        i <- i + 1;
    }
    $ret h;
}
$fn:"main"() -> int64 { $ret hash(0, 0); }
''')
def _():
    a = Asm(); f = a.off
    a.pro(4); a.spill(0, 0); a.spill(1, 1)
    a.imm(5); a.storel(2); a.imm(0); a.storel(3)
    a.label('head')
    a.binop(lambda: a.loadl(3), lambda: a.loadl(1), lambda: setcc(0xC, 'l')(a))
    a.test(); a.rel('0F84', 'exit', 'jz exit')
    # (h ^ load_u8(buf + i)) * 3
    def lhs():
        a.binop(lambda: a.loadl(2), lambda: (a.binop(lambda: a.loadl(0), lambda: a.loadl(3), lambda: a.b('4801D8', 'add rax, rbx')), a.b('0FB600', 'movzx eax, byte ptr [rax]')), lambda: a.b('4831D8', 'xor rax, rbx'))
    a.binop(lhs, lambda: a.imm(3), lambda: a.b('480FAFC3', 'imul rax, rbx')); a.storel(2)
    a.binop(lambda: a.loadl(3), lambda: a.imm(1), lambda: a.b('4801D8', 'add rax, rbx')); a.storel(3)
    a.rel('E9', 'head', 'jmp head')
    a.label('exit'); a.loadl(2); a.retjmp('h_epi'); a.label('h_epi'); a.epi()
    a.pro(0); a.imm(0); a.push(); a.imm(0); a.push(); a.b('5E', 'pop rsi'); a.b('5F', 'pop rdi'); a.rel('E8', f, 'call hash')
    a.retjmp('m_epi'); a.label('m_epi'); a.epi(); return a


# --------------------------------------------------------------------------------------------- review items D01-D07
@case('narrow-uint8-var', '$fn:"main"() -> int64 { $var: uint8 x <- 300; $ret x; }\n')
def _():
    a = Asm(); a.pro(1); a.imm(300); a.narrow('uint8'); a.storel(0); a.loadl(0); a.retjmp(); a.ret_epilogue(); return a

@case('narrow-bool-var', '$fn:"main"(int64 a) -> int64 { $var: bool b <- a; b <- a + 1; $ret b; }\n')
def _():
    a = Asm(); a.pro(2); a.spill(0, 0)
    a.loadl(0); a.narrow('bool'); a.storel(1)
    a.binop(lambda: a.loadl(0), lambda: a.imm(1), lambda: a.b('4801D8', 'add rax, rbx')); a.narrow('bool'); a.storel(1)
    a.loadl(1); a.retjmp(); a.ret_epilogue(); return a

@case('narrow-ret-uint8', '$fn:"f"(int64 a) -> uint8 { $ret a + 1; }\n$fn:"main"() -> int64 { $ret f(255); }\n')
def _():
    a = Asm(); f = a.off
    a.pro(1); a.spill(0, 0)
    a.binop(lambda: a.loadl(0), lambda: a.imm(1), lambda: a.b('4801D8', 'add rax, rbx')); a.narrow('uint8'); a.retjmp('f_epi'); a.label('f_epi'); a.epi()
    a.pro(0); a.imm(255); a.push(); a.b('5F', 'pop rdi'); a.rel('E8', f, 'call f'); a.retjmp('m_epi'); a.label('m_epi'); a.epi(); return a

@case('narrow-ret-bool', '$fn:"f"(int64 a) -> bool { $ret a; }\n$fn:"main"() -> int64 { $ret f(9); }\n')
def _():
    a = Asm(); f = a.off
    a.pro(1); a.spill(0, 0); a.loadl(0); a.narrow('bool'); a.retjmp('f_epi'); a.label('f_epi'); a.epi()
    a.pro(0); a.imm(9); a.push(); a.b('5F', 'pop rdi'); a.rel('E8', f, 'call f'); a.retjmp('m_epi'); a.label('m_epi'); a.epi(); return a

@case('narrow-field-uint8', '$struct: N { int64 x; uint8 b; }\n$fn:"main"(N n, int64 v) -> int64 { n.b <- v; $ret n.b; }\n')
def _():
    a = Asm(); a.pro(2); a.spill(0, 0); a.spill(1, 1)
    a.loadl(1); a.narrow('uint8'); a.b('4889C1', 'mov rcx, rax'); a.loadl(0); a.b('48894808', 'mov [rax+8], rcx')
    a.loadl(0); a.b('488B4008', 'mov rax, [rax+8]'); a.retjmp(); a.ret_epilogue(); return a

@case('narrow-params-uint8-bool', '$fn:"main"(uint8 a, bool b, int64 c) -> int64 { $ret c; }\n')
def _():
    a = Asm(); a.pro(3)
    a.spill(0, 0); a.loadl(0); a.narrow('uint8'); a.storel(0)
    a.spill(1, 1); a.loadl(1); a.narrow('bool'); a.storel(1)
    a.spill(2, 2)
    a.loadl(2); a.retjmp(); a.ret_epilogue(); return a

@case('void-fn-returns-zero', '$fn:"main"() { 77 + 1; }\n')
def _():
    a = Asm(); a.pro(0)
    a.binop(lambda: a.imm(77), lambda: a.imm(1), lambda: a.b('4801D8', 'add rax, rbx'))
    a.label('epi'); a.b('31C0', 'xor eax, eax   (void functions return 0)'); a.epi(); return a

@case('void-fn-ret-jumps-to-xor', '$fn:"main"(int64 a) { $if (a) { $ret; } a <- 5; }\n')
def _():
    a = Asm(); a.pro(1); a.spill(0, 0)
    a.loadl(0); a.test(); a.rel('0F84', 'after', 'jz after-if'); a.rel('E9', 'epi', 'jmp epilogue ($ret;)'); a.label('after')
    a.imm(5); a.storel(0)
    a.label('epi'); a.b('31C0', 'xor eax, eax   (void functions return 0)'); a.epi(); return a

@case('lit-adopts-unsigned-compare', '$fn:"main"(uint64 big) -> int64 { $ret 5 < big; }\n')
def _():
    a = Asm(); a.pro(1); a.spill(0, 0)
    a.binop(lambda: a.imm(5), lambda: a.loadl(0), lambda: setcc(2, 'b')(a)); a.retjmp(); a.ret_epilogue(); return a

@case('lit-adopts-unsigned-div', '$fn:"main"(uint64 big) -> int64 { $ret 7 // big; }\n')
def _():
    a = Asm(); a.pro(1); a.spill(0, 0)
    a.binop(lambda: a.imm(7), lambda: a.loadl(0), lambda: divblock(a, False)); a.retjmp(); a.ret_epilogue(); return a

@case('lit-lit-stays-literal-then-adopts', '$fn:"main"(uint64 big) -> int64 { $ret 1 + 2 < big; }\n')
def _():
    a = Asm(); a.pro(1); a.spill(0, 0)
    def lhs():
        a.binop(lambda: a.imm(1), lambda: a.imm(2), lambda: a.b('4801D8', 'add rax, rbx'))
    a.binop(lhs, lambda: a.loadl(0), lambda: setcc(2, 'b')(a)); a.retjmp(); a.ret_epilogue(); return a

@case('ptr-difference-is-signed', '$fn:"main"(ptr p, ptr q) -> int64 { $ret (p - q) < 0; }\n')
def _():
    a = Asm(); a.pro(2); a.spill(0, 0); a.spill(1, 1)
    def lhs():
        a.binop(lambda: a.loadl(0), lambda: a.loadl(1), lambda: a.b('4829D8', 'sub rax, rbx'))
    a.binop(lhs, lambda: a.imm(0), lambda: setcc(0xC, 'l')(a)); a.retjmp(); a.ret_epilogue(); return a

@case('ptr-compare-unsigned', '$fn:"main"(ptr p, ptr q) -> int64 { $ret p < q; }\n')
def _():
    a = Asm(); a.pro(2); a.spill(0, 0); a.spill(1, 1)
    a.binop(lambda: a.loadl(0), lambda: a.loadl(1), lambda: setcc(2, 'b')(a)); a.retjmp(); a.ret_epilogue(); return a

@case('unary-neg-bool-is-int64', '$fn:"main"(bool b) -> int64 { $ret (-b) < 0; }\n')
def _():
    a = Asm(); a.pro(1); a.spill_typed(0, 0, 'bool')
    def lhs():
        a.loadl(0); a.b('48F7D8', 'neg rax')
    a.binop(lhs, lambda: a.imm(0), lambda: setcc(0xC, 'l')(a)); a.retjmp(); a.ret_epilogue(); return a

@case('block-scope-slots-not-reused', '$fn:"main"() -> int64 { $if (1) { $var: int64 t <- 1; } $if (1) { $var: int64 t <- 2; } $ret 0; }\n')
def _():
    a = Asm(); a.pro(2)
    a.imm(1); a.test(); a.rel('0F84', 'l1', 'jz l1'); a.imm(1); a.storel(0); a.label('l1')
    a.imm(1); a.test(); a.rel('0F84', 'l2', 'jz l2'); a.imm(2); a.storel(1); a.label('l2')
    a.imm(0); a.retjmp(); a.ret_epilogue(); return a

@case('fn-name-not-in-rodata', '$fn:"main"() -> int64 { $ret "x"; }\n')
def _():
    a = Asm(); a.pro(0)
    a.b('48B8' + le64(0), 'mov rax, <rodata vaddr + 0> [FIX_RODATA]'); a.retjmp(); a.ret_epilogue()
    n = a.off - PRELUDE_LEN
    rv, bv = layout(n, 2)
    a.lines[3][0] = '48B8' + le64(rv + 0).upper()
    return a


@case('buf-declared-after-use-same-offsets', '$fn:"main"() -> int64 { $var: ptr p <- c; $ret 0; }\n$buf[uint8:1] a;\n$buf[uint8:17] b;\n$buf[uint8:1] c;\n')
def _():
    a = Asm(); a.pro(1)
    a.b('48B8' + le64(0), 'mov rax, <bss vaddr + 48> [FIX_BSS]'); a.storel(0)
    a.imm(0); a.retjmp(); a.ret_epilogue()
    n = a.off - PRELUDE_LEN
    rv, bv = layout(n, 0)
    a.lines[3][0] = '48B8' + le64(bv + 48).upper()
    return a

@case('struct-pointer-difference-is-signed', '$struct: N { int64 v; }\n$fn:"main"(N a, N b) -> int64 { $ret (a - b) < 0; }\n')
def _():
    a = Asm(); a.pro(2); a.spill(0, 0); a.spill(1, 1)
    def lhs():
        a.binop(lambda: a.loadl(0), lambda: a.loadl(1), lambda: a.b('4829D8', 'sub rax, rbx'))
    a.binop(lhs, lambda: a.imm(0), lambda: setcc(0xC, 'l')(a)); a.retjmp(); a.ret_epilogue(); return a

@case('struct-compare-unsigned', '$struct: N { int64 v; }\n$fn:"main"(N a, N b) -> int64 { $ret a < b; }\n')
def _():
    a = Asm(); a.pro(2); a.spill(0, 0); a.spill(1, 1)
    a.binop(lambda: a.loadl(0), lambda: a.loadl(1), lambda: setcc(2, 'b')(a)); a.retjmp(); a.ret_epilogue(); return a


def main():
    for f in os.listdir(HERE):
        if f.endswith('.vtra') or f.endswith('.hex'):
            os.remove(os.path.join(HERE, f))
    for name, src, build in cases:
        a = build()
        write_case(name, src, a)
    print(len(cases), 'cases')


if __name__ == '__main__':
    main()
