# ROM-level end-to-end instruction-extension verification on our hardware:
# LUI 0x1000, signed SLT (-3 < 4), BLT (-3 < 4), BLT false (4 < -3).
# PASS writes 0x1001 to LED MMIO 0x200; FAIL writes 0x4000.
.section .text
.globl _start
_start:
    addi t0, zero, 512
    lui t1, 0x1
    addi t2, zero, -3
    addi t3, zero, 4
    slt t4, t2, t3
    addi t5, zero, 1
    bne t4, t5, fail
    slt t4, t3, t2
    bne t4, zero, fail
    blt t2, t3, check_false
    beq zero, zero, fail
check_false:
    blt t3, t2, fail
    or t6, t1, t5
    sw t6, 0(t0)
pass_loop:
    beq zero, zero, pass_loop
fail:
    lui t6, 0x4
    sw t6, 0(t0)
fail_loop:
    beq zero, zero, fail_loop
