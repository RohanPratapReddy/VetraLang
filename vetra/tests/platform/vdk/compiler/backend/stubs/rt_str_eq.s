# the string compare stub: a = rdi:rsi (pointer, length), b = rdx:rcx; eax = 1 when length and bytes are equal, else 0; no stack
cmp rsi, rcx
jne unequal
again:
test rsi, rsi
je equal
movzx eax, byte ptr [rdi]
cmp al, [rdx]
jne unequal
inc rdi
inc rdx
dec rsi
jmp again
equal:
mov eax, 1
ret
unequal:
xor eax, eax
ret
