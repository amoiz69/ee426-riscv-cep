# task2.s - EE426 Lab 2, Task 2: test program for bne (sum of 1..10)
# Correct result: 55 stored at address 100.
main: addi x5, x0, 0 # sum = 0
    addi x6, x0, 10 # i = 10
loop: add x5, x5, x6 # sum = sum + i
    addi x6, x6, -1 # i = i - 1
    bne x6, x0, loop # repeat while i != 0
    beq x5, x6, done # 55 != 0: not taken
    sw x5, 100(x0) # mem[100] = 55
done: beq x0, x0, done # infinite loop
