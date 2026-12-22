# RV32I shift and branch self-test. Every failure stores -1 at byte 100.
# x1 = 1, x2 = -8, x3 = 2, x4 = 31, x5 = 34 (masked to 2).
main:
    addi x1, x0, 1
    addi x2, x0, -8
    addi x3, x0, 2
    addi x4, x0, 31
    addi x5, x0, 34
    addi x6, x0, 4
    sll  x7, x1, x5
    bne  x7, x6, fail
    slli x8, x1, 31
    sll  x9, x1, x4
    bne  x8, x9, fail
    srli x10, x8, 31
    bne  x10, x1, fail
    srl  x11, x2, x3       # 0x3ffffffe
    srli x12, x2, 2
    bne  x11, x12, fail
    sra  x13, x2, x5       # 0xfffffffe
    addi x14, x0, -2
    bne  x13, x14, fail
    srai x15, x2, 2
    bne  x15, x14, fail
    bne  x11, x13, unequal # same operand and count, different sign fill
    jal  x0, fail
unequal:
    srai x16, x8, 31
    addi x17, x0, -1
    bne  x16, x17, fail
    slli x18, x2, 0
    bne  x18, x2, fail
    srl  x19, x8, x0
    bne  x19, x8, fail
    sra  x20, x6, x3
    bne  x20, x1, fail
    slli x21, x8, 1        # bit 31 falls off
    bne  x21, x0, fail
    sw   x11, 96(x0)
    lw   x22, 96(x0)
    bne  x22, x11, fail
    xor  x23, x22, x13     # 0xc0000000
    srli x24, x23, 24      # pass signature = 192
    sw   x24, 100(x0)
done:
    beq  x0, x0, done
fail:
    addi x24, x0, -1
    sw   x24, 100(x0)
    beq  x0, x0, done
