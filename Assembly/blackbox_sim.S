# BLACK BOX: PROTOCOL ZERO / RV32I, no pseudo instruction dependencies.
# New CPU instructions: LUI, SLT, BLT. XORI is already supported in base OEL.
# 0x200 LEDs (write), 0x208 seven-segment mode (write), 0x300 SW, 0x304 BTN_C (read).
# Stage 1 key = 0x27C5. Stage 2 key = 0x27C5 XOR 0x05A5 = 0x2260.
# BTN_U hardware reset restarts the entire program.
# addi a0, zero, 2 and addi a0, zero, 2 tokens are substituted at build time.
.section .text
.globl _start
_start:
    addi sp, zero, 496         # stack top within 512-byte RAM; 16-byte aligned
    addi s3, zero, 768         # switch MMIO 0x300
    addi s4, zero, 772         # debounced submit MMIO 0x304
    addi s5, zero, 512         # LED output MMIO 0x200
    addi s6, zero, 520         # seven segment mode 0x208
    addi s0, zero, 1           # stage 1
    lui  s1, 0x2              # NEW LUI -> 0x00002000
    addi s1, s1, 0x7c5        # stage 1 key 0x27c5
    addi s2, zero, 8           # attempts remaining
    lui  s7, 0x1              # stage 1 status LED12
    addi a0, zero, 1           # display COdE
    jal  ra, set_display
    jal  ra, show_ready

wait_press:
    lw   t0, 0(s4)            # 0 until stable BTN_C press
    beq  t0, zero, wait_press
    lw   s8, 0(s3)            # capture full 16-bit switch guess ONCE
wait_release:
    lw   t0, 0(s4)
    bne  t0, zero, wait_release # one evaluation per full press+release

    beq  s8, s1, correct_guess
    addi s2, s2, -1           # failed attempt
    add  a0, s8, zero         # guess -> feedback routine
    jal  ra, evaluate_guess
    jal  ra, show_feedback    # outputs stage, attempts, nibble clues
    addi a0, zero, 6          # display FAIL briefly
    jal  ra, set_display
    addi a0, zero, 2               # assembly-only visual hold
    jal  ra, delay
    addi a0, zero, 2          # display HInt after FAIL
    jal  ra, set_display
    slt  t0, zero, s2         # NEW SLT: attempts remaining > 0?
    beq  t0, zero, lockdown
    beq  zero, zero, wait_press

correct_guess:
    addi t0, zero, 1
    beq  s0, t0, advance_stage
    beq  zero, zero, success

advance_stage:
    addi s0, zero, 2
    xori s1, s1, 0x5a5        # existing XORI: encrypted new key (0x2260)
    addi s2, zero, 8          # fresh attempt limit
    lui  s7, 0x2              # stage 2 status LED13
    addi a0, zero, 3          # display PH-2
    jal  ra, set_display
    jal  ra, show_ready
    beq  zero, zero, wait_press

# Two-level stack call: show_feedback saves RA and s9, then calls write_led.
# Input a0 = up to 8 clue bits (00 right, 01 low, 10 high for each nibble).
show_ready:
    addi a0, zero, 0
    beq  zero, zero, show_feedback
show_feedback:
    addi sp, sp, -16
    sw   ra, 12(sp)
    sw   s9, 8(sp)
    addi t0, zero, 8
    sll  s9, s2, t0           # attempts into LED11:8
    or   s9, s9, s7          # stage LED12 or LED13
    or   s9, s9, a0          # low 8 bits: clues
    add  a0, s9, zero
    jal  ra, write_led        # nested subroutine; RA preserved on stack
    lw   s9, 8(sp)
    lw   ra, 12(sp)
    addi sp, sp, 16
    jalr zero, 0(ra)

# Four-nibble comparator: low nibble -> LED1:0, then 3:2,5:4,7:6.
# Return a0 = clue bits.
evaluate_guess:
    add  t0, a0, zero         # guess (16 bits)
    add  t1, s1, zero         # secret
    addi t2, zero, 0          # feedback accumulator
    addi t3, zero, 0          # nibble shift: 0 4 8 12
    addi t4, zero, 0          # clue shift: 0 2 4 6
    addi a3, zero, 4          # four digits
compare_loop:
    srl  t5, t0, t3
    andi t5, t5, 15
    srl  t6, t1, t3
    andi t6, t6, 15
    beq  t5, t6, digit_equal
    blt  t5, t6, digit_low    # NEW BLT, signed comparison of 0..15
    addi a1, zero, 2          # guessed digit > secret digit
    beq  zero, zero, append_clue
digit_low:
    addi a1, zero, 1          # guessed digit < secret digit
    beq  zero, zero, append_clue
digit_equal:
    addi a1, zero, 0
append_clue:
    sll  a1, a1, t4
    or   t2, t2, a1
    addi t3, t3, 4
    addi t4, t4, 2
    addi a3, a3, -1
    bne  a3, zero, compare_loop
    add  a0, t2, zero
    jalr zero, 0(ra)

set_display:
    sw   a0, 0(s6)            # 0x208 peripheral
    jalr zero, 0(ra)
write_led:
    sw   a0, 0(s5)            # 0x200 LED peripheral
    jalr zero, 0(ra)

# Assembly delay loop only. Exact visual speed depends on 1MHz CPU enable.
delay:
    addi a0, a0, -1
    bne  a0, zero, delay
    jalr zero, 0(ra)

lockdown:
    addi a0, zero, 5           # LOC on 7-segment display
    jal  ra, set_display
    # The alarm is a CPU-executed assembly program. All visual timing below
    # uses instruction loops; no hardware LED timer or hardwired animation.
    # Each call to alarm_frame writes its pattern via SW at MMIO address 0x200.
lock_loop:
    addi a0, zero, -1          # 0xFFFF - full violent blast
    jal  ra, alarm_frame
    addi a0, zero, 0           # 0x0000 - total blackout
    jal  ra, alarm_frame
    lui  a0, 0xB
    addi a0, a0, -1366        # 0xAAAA - odd-numbered LEDs
    jal  ra, alarm_frame
    lui  a0, 0x5
    addi a0, a0, 1365         # 0x5555 - opposite LEDs
    jal  ra, alarm_frame
    lui  a0, 0xF
    addi a0, a0, 240          # 0xF0F0 - strobing four-bit banks
    jal  ra, alarm_frame
    lui  a0, 0x1
    addi a0, a0, -241         # 0x0F0F - opposite four-bit banks
    jal  ra, alarm_frame
    addi a0, zero, -1         # full blast again
    jal  ra, alarm_frame
    addi a0, zero, 0           # hard blackout
    jal  ra, alarm_frame
    lui  a0, 0x10
    addi a0, a0, -256         # 0xFF00 - left half
    jal  ra, alarm_frame
    addi a0, zero, 255        # 0x00FF - right half
    jal  ra, alarm_frame
    lui  a0, 0xC
    addi a0, a0, 963          # 0xC3C3 - split/center bands
    jal  ra, alarm_frame
    lui  a0, 0x4
    addi a0, a0, -964         # 0x3C3C - complementary bands
    jal  ra, alarm_frame
    beq  zero, zero, lock_loop

# Frame routine: saves return address on RAM stack before nested calls.
# Only assembly code can change LED output or set the visual pace.
alarm_frame:
    addi sp, sp, -16
    sw   ra, 12(sp)
    jal  ra, write_led
    addi a0, zero, 2          # about 0.13 s/frame @ 1MHz effective CPU rate
    jal  ra, delay
    lw   ra, 12(sp)
    addi sp, sp, 16
    jalr zero, 0(ra)
success:
    addi a0, zero, 4          # OPEn status
    jal  ra, set_display
    lui  s10, 0x8             # LED15: access granted
    addi s9, zero, 1
success_anim:
    or   a0, s10, s9
    jal  ra, write_led
    addi a0, zero, 2
    jal  ra, delay
    add  s9, s9, s9           # shift one lit bit across LED7:0
    addi t0, zero, 128
    blt  t0, s9, success_hold # NEW BLT also controls visual finale
    beq  zero, zero, success_anim
success_hold:
    addi a0, zero, -1         # all 16 LEDs ON
    jal  ra, write_led
    beq  zero, zero, success_hold
