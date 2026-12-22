# task1.s - EE426 Lab 2, Task 1: test program for xor and xori
# Correct result: 0x66 (102) stored at address 100.
main: addi x5, x0, 0x0F # x5 = 0x0F
    xori x6, x5, 0x3C # x6 = 0x0F XOR 0x3C = 0x33
    addi x7, x0, 0x55 # x7 = 0x55
    xor x8, x6, x7 # x8 = 0x33 XOR 0x55 = 0x66
    xori x9, x8, -1 # x9 = NOT x8 = 0xFFFFFF99
    xor x9, x9, x8 # x9 = 0xFFFFFFFF (all ones)
    addi x9, x9, 1 # x9 = 0
    beq x9, x0, ok # taken if xor/xori work
    addi x8, x0, 0 # must not execute
ok: sw x8, 100(x0) # mem[100] = 0x66
done: beq x0, x0, done # infinite loop
