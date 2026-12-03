# FINAL RELEASE - BLACK BOX PROTOCOL ZERO / 2026-12-03

**Start here.** The default `BlackBox_Top` builds the playable security terminal with
an enhanced **12-beat software-controlled lockdown alarm**. No FPGA hardware
animation counter or LED delay logic has been added: every alarm frame is
written by the CPU using `sw`, with timing produced by assembly delay loops.

What changed from the prior BLACK BOX ZIP:
- A loud-looking visual alarm at `LOC`: `FFFF -> 0000 -> AAAA -> 5555 ->
  F0F0 -> 0F0F -> FFFF -> 0000 -> FF00 -> 00FF -> C3C3 -> 3C3C`, repeating
  until BTN_U hardware reset. This is VISUAL only, not an audible alarm.
- A two-stage switch synchronizer on the 100 MHz input side (no additional game
  delay); **stabilize DIP switches before pressing BTN_C**.
- An additional `tb_LockdownAlarm.v` regression test and `0x2000 -> 0x1715`
  high-nibble regression in `tb_BlackBox.v`.
- Updated ROM machine code compiled from the included assembly; optional
  switch and game-trace probes retained under `Diagnostics/` (NOT included
  in normal Vivado imports).
- Read `Docs/FINAL_FPGA_TEST_PLAN.md` for the exact test procedure.

**Verification disclosure:** The final ROM passed compiler + independent
RV32I instruction-level tests, including all twelve alarm frames in order.
The final revised RTL and alarm have NOT yet been simulated in Vivado or
physically tested on the Basys 3. The previously tested diagnostic build did
successfully show `PH-2` and `OPEn` on your physical board. The original
normal-game build previously produced an inconsistent `0x2000` clue in some
hardware runs. The input synchronizer and 0x2000 regression are prudent
changes, not proof that the root cause is fixed. Treat this as a final
**verification candidate**, not a guaranteed production-passed bitstream.

---

# BLACK BOX: PROTOCOL ZERO - Complete Vivado Course Project

**Target:** Digilent Basys 3, Xilinx Artix-7 `xc7a35tcpg236-1`  
**Project scope:** Course Project Tasks 1 (original Lab 10 countdown), 2a (new three RISC-V instructions with assembly + stack), 2b (playable FPGA security terminal).  
**Important:** The supplied HDL has **NOT been run through Vivado or tested on a physical FPGA** in this environment. Assembled ROMs and an independent instruction-level CPU emulator have passed the included reference checks. You MUST run Vivado simulation, synthesis, implementation, timing, and physical board tests yourself.

## 1. Files to add to Vivado

Select the Basys 3 board if available, else part `xc7a35tcpg236-1`.

| Fileset | Include |
|---|---|
| Design Sources | ALL `.v` files from `RTL/` (do **not** add optional clock variant at first) |
| Design Sources (memory) | ALL `ROM/*_words.mem` files as **Memory Initialization Files** |
| Simulation Sources | ALL `.v` files from `Simulation/` |
| Constraints | Only `Constraints/Basys3_BlackBox.xdc` |

**Do not add the `*_bytes.mem` files to Vivado.** They are archival byte dumps and are **not** used by the new word-oriented ROM. All filenames are ASCII-safe. Do not carry over any Lab 8/9/11 XDC.

### Easier: Create the project from Tcl

1. Extract the full ZIP to `C:/VivadoProjects/BLACK_BOX_PROTOCOL_ZERO/` (ASCII path, no spaces).
2. Open Vivado, then **Tools -> Run Tcl Script**, select `Tools/create_vivado_project.tcl`. Alternatively use the Tcl Console:
   ```tcl
   source C:/VivadoProjects/BLACK_BOX_PROTOCOL_ZERO/Tools/create_vivado_project.tcl
   ```
3. The script creates `vivado_project/BLACK_BOX_PROTOCOL_ZERO.xpr` and sets design top `BlackBox_Top` and simulation top `tb_BlackBox`.
4. Ensure the `.mem` files are in Sources under **Memory Initialization Files**.

## 2. Run simulations BEFORE synthesis

Change ONLY the **Simulation Top** to run each test:

| Simulation Top | What it verifies | Expected Tcl Console message |
|---|---|---|
| `tb_InstructionExtensions` | NEW `LUI`, `SLT`, `BLT`, including signed less-than true and false | `PASS ISA EXTENSIONS LUI SLT BLT` |
| `tb_Lab10Countdown` | Project Task 1 original Lab 10 countdown | `PASS PROJECT TASK 1` |
| `tb_BlackBox` | Security stages, feedback, stack restoration, unlock, eight-guess lockdown | `ALL BLACKBOX TESTS PASSED` |
| `tb_LockdownAlarm` | NEW: 12 alternating whole-board alarm LED frames after 8 misses | `ALL LOCKDOWN ALARM TESTS PASSED` |
| `tb_1MHzEnable` | Exactly 1 instruction-enable pulse every 100 board clocks | `PASS 1MHz effective CPU cycle rate` |

In Vivado: **Simulation Sources > right-click testbench > Set as Top > Flow Navigator > Run Simulation > Run Behavioral Simulation > Run All**. Capture waveforms with `pc`, `inst`, `physical_sw`, `reset_button`, `physical_leds`, `display_mode`, `dut.u_rf.regs[2]`, `dut.aluCtrl`, `dut.branchTaken`. You may need to expand `dut` in Scopes for internal signals.

The testbenches are written for Vivado XSIM, but have not been actually executed through XSIM here. If any test fails, do **NOT** claim the project has passed: examine the Tcl Console and correct the RTL or memory-file path.

## 3. FPGA BITSTREAM - Project Task 1 (original countdown)

1. Close the simulator. Under Design Sources select `Lab10_Top` > **Set as Top**.
2. Check active XDC is `Basys3_BlackBox.xdc`.
3. **Run Synthesis -> Run Implementation -> Generate Bitstream -> Open Hardware Manager -> Program Device**.
4. Press **BTN_U** for a moment to initialize. Set SW3:0 = `0011` (SW1+SW0 ON) and all other switches OFF.
5. The LED binary display should count **3 -> 2 -> 1 -> 0** (then repeat while the switch input remains nonzero). `BTN_C` acts as a reset/cancel request for Lab 10's assembly.
6. Confirm that the countdown pause is created by the assembly loop in `fsm_hardware.S`, not by any FPGA timing-delay module.

## 4. FPGA BITSTREAM - Project Task 2b (BLACK BOX)

1. Select `BlackBox_Top` as **Design Top**.
2. RESET the old synthesis/implementation runs after changing Top; regenerate bitstream and PROGRAM the **new** device file.
3. Press BTN_U briefly to restart. The 7-segment display shows approximately **`COdE`**. LEDs should show `0x1800` (8 attempts in bits 11:8 and stage1 in bit12).
4. Set a 16-bit guess with SW15:0. Press and **hold BTN_C ~50-100 ms**, then release it. The assembly captures one guess per press/release.
5. After an incorrect guess, the 7-segment display briefly shows **`FAIL`**, then **`HInt`**. LEDs 7:0 encode clues: for each nibble, `00=correct`, `01=too low`, `10=too high`. LEDs 11:8 show remaining attempts.
6. Stage 1 secret is **`0x27C5`**. Set these switches ON: **SW0, SW2, SW6, SW7, SW8, SW9, SW10, SW13**. Press & release BTN_C. Expected LEDs `0x2800`, 7-segment approx. `PH-2`.
7. The existing XORI instruction transforms the first secret with `0x05A5` to make stage 2 secret **`0x2260`**. Set **SW5, SW6, SW9, SW13** ON. All others OFF. Press & release BTN_C.
8. The display shows **`OPEn`**, LED15 turns on, and LED7:0 play an assembly-generated sweep before all LEDs settle ON (`0xFFFF`).
9. To test lockdown, reset with BTN_U and submit **eight incorrect guesses**, e.g., all switches ON (`0xFFFF`) eight times. the LEDs slam through twelve flashing/alarm patterns and the display reads approximately `LOC ` until BTN_U resets it. See `Docs/FINAL_FPGA_TEST_PLAN.md`.

IMPORTANT: SW13 is a **data bit of the 16-bit code**, **NOT** reset on this project. Hardware reset = BTN_U; submit = BTN_C.

## 5. New instructions (count exactly three)

- **LUI**, U-type immediate (`0x37`): `MainControl.v`, `immGen.v`, `TopLevelProcessor.v` write-back.
- **SLT**, signed R-type compare (`0x33/funct3=010`): `ALUControlUnit.v`, `RV32ALU.v`.
- **BLT**, signed branch (`0x63/funct3=100`): `ALUControlUnit.v`, `RV32ALU.v`, `TopLevelProcessor.v` branch logic.
- **XORI is already supported by the original OEL.** It powers cipher transformation but **does not count** as a newly added instruction.

See `Docs/MODULE_CHANGES.md` for exact snippets and `Assembly/blackbox_hw.S` for the Task 2a program. The stack contains 16-byte subroutine frames; `ra` and `s9` are saved/restored before return.

## 6. 1MHz clock requirement

**Read `Docs/CLOCK_REQUIREMENT.md` carefully.** The recommended default design uses a single 100MHz oscillator and **one CPU retirement enable every 100 cycles**, yielding exactly 1 million instruction cycles/second. This is *functionally* a 1MHz CPU but **not a physical 1MHz clock net**. An optional literal 1MHz clock variant exists, but requires separate Vivado timing/clock-route/CDC verification; only use it if the professor requires a physical 1MHz CPU clock.

No hardware delay circuits drive game pacing; game FAIL, unlock sweep, and lockdown sequences are produced solely by assembly software delay loops. Hardware debounce and seven-segment multiplex refresh are separate peripheral interface mechanisms.

## 7. Reports and evidence

After implementing the top you intend to demonstrate:
- **Open Elaborated Design -> Schematic**: capture top-level processor datapath.
- **Open Synthesized Design -> Report Utilization**: capture actual LUTs, FFs, RAMs and DSPs.
- **Open Implemented Design -> Report Timing Summary**: capture WNS/TNS/WHS/THS and check unconstrained paths.
- Open Implemented Design, run Tcl `source .../Tools/report_after_implementation.tcl` for report text files.
- In the final **course project report**, include assembly program, new-instruction module names and relevant snippets, waveforms, screenshots and real metrics; **do not paste full Verilog files** into the report.

## 8. Runtime build and reference check (outside Vivado)

Requires LLVM Clang with RV32 target + llvm-objcopy, and Python 3:

```bash
python Tools/build_programs.py
python Tools/reference_rv32.py
```

Generated ROMs and the Python reference-model checks were run successfully when this ZIP was built; see `Docs/REFERENCE_CHECK_LOG.txt`. The Python interpreter verifies machine-code behavior independently, not actual synthesized hardware.

## 9. Dedicated hardware proof of all three new instructions

To make the rubric's **"all added instructions demonstrated on hardware"** requirement easy to defend:

1. Set `ISATest_Top` as **Design Top** and regenerate the .bit file (this is a separate programming pass).
2. Program Basys 3 and press BTN_U.
3. Expect only **LED12 and LED0 ON**, corresponding to `0x1001`: signed SLT and BLT comparisons and the LUI mask all passed.
4. **LED14 ON (`0x4000`) means a self-test failure**.
5. Show the actual `Assembly/isa_extensions_test.S` and `Simulation/tb_InstructionExtensions.v` code to your professor. This ROM independently exercises signed true and false cases, rather than relying only on the security game's use of the instructions.

Then restore `BlackBox_Top` for the actual game demo. The software is already pre-assembled into the provided `_words.mem` files, so you do not need Clang installed on your Vivado PC unless you edit the assembly.
