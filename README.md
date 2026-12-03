# BLACK BOX: PROTOCOL ZERO
### A 32-bit Single-Cycle RISC-V FPGA Course Project

**Course:** Computer Architecture  
**Instructor:** Professor Hussain Pervez  
**Students:** Arsalan Rashid (12008) and Abdullah Rasool (11014)  Wasay Ali (wa11538)
**Target board:** Digilent Basys 3  
**FPGA:** Xilinx Artix-7 `xc7a35tcpg236-1`

BLACK BOX: PROTOCOL ZERO is an interactive two-stage security terminal built around a 32-bit single-cycle RISC-V processor. The project combines Verilog RTL, RISC-V assembly, instruction extensions, memory-mapped I/O, simulation, and FPGA hardware demonstration.

It covers the three course-project tasks:
- **Task 1:** Run the original Lab 10 countdown program on the integrated processor.
- **Task 2a:** Write and verify an assembly program that uses the stack and three new RISC-V instructions.
- **Task 2b:** Run the BLACK BOX security game on the FPGA.

> **Verification status:** The assembly programs and generated ROM images passed compiler and independent instruction-level reference checks when this release was prepared. The final revised RTL, including the updated switch synchronizer and 12-pattern lockdown alarm, has **not yet been run through Vivado simulation or physically tested on the Basys 3**. A previously tested diagnostic build successfully displayed `PH-2` and `OPEn` on the physical board. The earlier normal-game build showed an inconsistent clue for input `0x2000` in some hardware runs. The changes in this release are intended to address and retest that behavior; they are not proof that the issue is fixed. Complete the tests below before claiming final hardware verification.

---

## Contents
- [Project overview](#project-overview)
- [Processor architecture](#processor-architecture)
- [New RISC-V instructions](#new-risc-v-instructions)
- [Repository structure](#repository-structure)
- [Requirements](#requirements)
- [Import into Vivado](#import-into-vivado)
- [Behavioral simulation](#behavioral-simulation)
- [Task 1: Lab 10 countdown](#task-1-lab-10-countdown)
- [Task 2a: Stack and new instructions](#task-2a-stack-and-new-instructions)
- [Task 2b: BLACK BOX game](#task-2b-black-box-game)
- [Lockdown alarm](#lockdown-alarm)
- [1 MHz requirement](#1-mhz-requirement)
- [Build and reference checks](#build-and-reference-checks)
- [Implementation reports](#implementation-reports)
- [Verification checklist](#verification-checklist)
- [Team](#team)

---

## Project overview

The processor executes a RISC-V assembly program that turns the Basys 3 into a two-stage security terminal.

1. **Stage 1:** The player enters a 16-bit code. Incorrect guesses produce per-nibble clues. A correct guess advances to Stage 2.
2. **Stage 2:** The program uses the existing `XORI` instruction to transform the first secret into a second secret. A correct second guess opens the vault and starts a success LED sequence.
3. **Lockdown:** Eight incorrect guesses trigger a repeating visual LED alarm and display `LOC` until the hardware reset button is pressed.

The switches provide the 16-bit guess, a push button submits it, the seven-segment display shows the game state, and LEDs show clues, attempts remaining, and game effects.

### Main features
- 32-bit single-cycle RISC-V processor written in Verilog.
- Program Counter, instruction memory, register file, ALU, control units, immediate generator, and memory-mapped I/O.
- Three added instructions: `LUI`, `SLT`, and `BLT`.
- Stack-based subroutine handling in assembly.
- Synchronized switch inputs and debounced button input.
- Two-stage security game with an eight-attempt limit.
- Twelve-frame software-controlled visual lockdown alarm.

---

## Processor architecture

The processor uses a single-cycle datapath. Its main modules include:

| Module | Purpose |
|---|---|
| `ProgramCounter` | Holds the address of the current instruction. |
| `instructionMemory` | Supplies the instruction at the current instruction address. |
| `RegisterFile` | Stores general-purpose registers and supplies operands. |
| `RV32ALU` | Performs arithmetic, logical, and comparison operations. |
| `MainControl` | Decodes the opcode and generates main control signals. |
| `ALUControlUnit` | Selects the ALU operation. |
| `immGen` | Extracts and extends instruction immediate values. |
| `DataMemoryIO` | Handles data-memory and memory-mapped peripheral access. |
| `ProgramCounter` / branch logic | Selects the next instruction address. |
| `SevenSegStatus` | Displays processor and game status. |
| `ButtonDebounce` | Prevents one physical button press from being read as multiple presses. |

### Memory-mapped I/O

The assembly accesses switches and LEDs through the processor's memory/address-decoding path. The register file is not connected directly to the board LEDs or switches. Normal load and store instructions are used, for example:

```asm
lui  x5, 0x10000     # Set up the memory-mapped I/O base
lw   x6, 0(x5)       # Read the switch value
addi x6, x6, 1       # Process the value
sw   x6, 4(x5)       # Write a value to the LED address
```

The exact address decoding is implemented in the supplied RTL. Refer to `DataMemoryIO.v` and the project source for the address map.

---

## New RISC-V instructions

Exactly three instructions are added to the base processor:

| Instruction | Function | Main RTL modules changed |
|---|---|---|
| `LUI` | Loads an upper immediate into the destination register. | `MainControl.v`, `immGen.v`, `TopLevelProcessor.v` |
| `SLT` | Signed comparison: writes `1` if `rs1` is less than `rs2`, otherwise writes `0`. | `ALUControlUnit.v`, `RV32ALU.v` |
| `BLT` | Branches to the target when signed `rs1` is less than signed `rs2`. | `ALUControlUnit.v`, `RV32ALU.v`, `TopLevelProcessor.v` |

`XORI` is already supported by the original OEL processor. It is used for the second-stage secret transformation, but it does **not** count as a newly implemented instruction.

See `Docs/MODULE_CHANGES.md` for implementation notes. The Task 2a assembly is `Assembly/blackbox_hw.S`; the dedicated instruction test is `Assembly/isa_extensions_test.S`.

### Stack use

The Task 2a assembly uses 16-byte subroutine stack frames. The return address (`ra`) and saved register `s9` are stored before use and restored before returning from the subroutine.

---

## Repository structure

```text
blackbox_CA_project/
├── RTL/                 # Verilog processor and board modules
├── ROM/                 # Instruction-memory initialization files
├── Simulation/          # Verilog testbenches
├── Constraints/         # Basys 3 XDC pin constraints
├── Assembly/            # RISC-V assembly source programs
├── Tools/               # Vivado setup, build, and report scripts
├── Docs/                # Design notes, module changes, and test plan
├── Diagnostics/         # Optional diagnostic designs and probes
└── README.md
```

Use the actual filenames and folders in the repository if they differ from this overview. Diagnostic designs are optional and should not be added to the normal Vivado project unless running a diagnostic test.

---

## Requirements

- Xilinx **Vivado** with support for the Basys 3 / Artix-7.
- Digilent **Basys 3** FPGA board for hardware demonstrations.
- USB programming cable and board drivers.
- Python 3 for helper scripts.
- LLVM Clang with an RV32 target and `llvm-objcopy` only if rebuilding ROM images after editing assembly.

Select the Basys 3 board in Vivado, or select FPGA part:

```text
xc7a35tcpg236-1
```

Use an ASCII-only project path without spaces or unusual characters, for example:

```text
C:/VivadoProjects/BLACK_BOX_PROTOCOL_ZERO/
```

---

## Import into Vivado

### Recommended: use the Tcl setup script

1. Extract the project to an ASCII-only path such as `C:/VivadoProjects/BLACK_BOX_PROTOCOL_ZERO/`.
2. Open Vivado and select **Tools → Run Tcl Script**.
3. Select `Tools/create_vivado_project.tcl`.
4. The script is intended to create `vivado_project/BLACK_BOX_PROTOCOL_ZERO.xpr`.
5. Confirm `BlackBox_Top` is the design top and `tb_BlackBox` is the initial simulation top.
6. Confirm the `.mem` files appear as **Memory Initialization Files**.

Alternatively, run this in the Vivado Tcl Console:

```tcl
source C:/VivadoProjects/BLACK_BOX_PROTOCOL_ZERO/Tools/create_vivado_project.tcl
```

### Manual import

| Vivado fileset | Add |
|---|---|
| Design Sources | All `.v` files from `RTL/`. Do not add the optional clock variant initially. |
| Memory Initialization Files | All `ROM/*_words.mem` files. |
| Simulation Sources | All `.v` files from `Simulation/`. |
| Constraints | `Constraints/Basys3_BlackBox.xdc` only. |

**Do not add `*_bytes.mem` files to Vivado.** They are archival byte dumps and are not used by the word-oriented instruction ROM. Do not reuse XDC files from earlier labs.

---

## Behavioral simulation

Run the simulations before synthesis and FPGA programming.

In Vivado:
1. Expand **Simulation Sources**.
2. Right-click the required testbench and select **Set as Top**.
3. Select **Run Simulation → Run Behavioral Simulation**.
4. Select **Run All**.
5. Check the Tcl Console and save the waveform screenshots.

| Simulation top | What it checks | Expected console message |
|---|---|---|
| `tb_InstructionExtensions` | `LUI`, `SLT`, and `BLT`, including signed true/false comparisons. | `PASS ISA EXTENSIONS LUI SLT BLT` |
| `tb_Lab10Countdown` | Task 1: original Lab 10 countdown. | `PASS PROJECT TASK 1` |
| `tb_BlackBox` | Game stages, feedback, stack restoration, unlock, and eight-guess lockdown. | `ALL BLACKBOX TESTS PASSED` |
| `tb_LockdownAlarm` | Twelve repeating LED alarm frames after eight misses. | `ALL LOCKDOWN ALARM TESTS PASSED` |
| `tb_1MHzEnable` | One CPU instruction-enable pulse for every 100 board-clock cycles. | `PASS 1MHz effective CPU cycle rate` |

Useful waveform signals include `pc`, `inst`, `physical_sw`, `reset_button`, `physical_leds`, `display_mode`, `dut.u_rf.regs[2]`, `dut.aluCtrl`, and `dut.branchTaken`. Expand the DUT in the simulator's **Scopes** panel to find internal signals.

> The testbenches are written for Vivado XSIM, but the final RTL and alarm have not yet been executed in XSIM for this release. If a test fails, inspect the Tcl Console, RTL, ROM paths, and testbench setup. Do not claim a test passed unless Vivado actually runs it successfully.

---

## Task 1: Lab 10 countdown

Task 1 runs the original Lab 10 assembly program on the integrated processor.

1. Close the simulator.
2. Select `Lab10_Top` in Design Sources and choose **Set as Top**.
3. Confirm `Constraints/Basys3_BlackBox.xdc` is active.
4. Run **Synthesis**, **Implementation**, and **Generate Bitstream**.
5. Open Hardware Manager and program the Basys 3.
6. Press `BTN_U` briefly to initialize.
7. Set `SW3:0` to `0011` (turn `SW1` and `SW0` ON; other switches OFF).
8. Observe the binary LED countdown.

Expected sequence:

```text
3 -> 2 -> 1 -> 0
```

The countdown repeats while the switch input remains nonzero. `BTN_C` acts as the reset/cancel request for the Lab 10 assembly program. The visible pause is created by the software loop in `Assembly/fsm_hardware.S`, not by a separate FPGA hardware delay module.

---

## Task 2a: Stack and new instructions

Task 2a demonstrates the three added instructions in assembly and simulation:

- `LUI`
- `SLT`
- `BLT`

Relevant files:
- `Assembly/blackbox_hw.S`
- `Assembly/isa_extensions_test.S`
- `Simulation/tb_InstructionExtensions.v`

The program uses 16-byte stack frames and saves/restores `ra` and `s9` around a subroutine.

Run `tb_InstructionExtensions` and verify the actual PASS message and waveform. The test checks signed comparison cases that should evaluate both true and false.

### Hardware self-test

The project includes a separate top-level test for demonstrating the new instructions on the Basys 3:

1. Set `ISATest_Top` as **Design Top**.
2. Regenerate the bitstream and program the board. This is a separate programming pass from the game.
3. Press `BTN_U`.
4. Check the LEDs.

Expected:
- `LED12` and `LED0` ON (`0x1001`) means the self-test passed.
- `LED14` ON (`0x4000`) indicates a self-test failure.

Show the assembly source and `tb_InstructionExtensions` when explaining the result. After this test, restore `BlackBox_Top` as the design top and generate its bitstream for the game demonstration.

---

## Task 2b: BLACK BOX FPGA game

### Board controls

| Control | Function |
|---|---|
| `BTN_U` | Hardware reset/restart. |
| `BTN_C` | Submit a switch guess. Press and release for each guess. |
| `SW15:0` | 16-bit code input. |
| `LED15:0` | Attempts, stage status, clues, and game effects. |
| Seven-segment display | Shows the current game state. |

**Important:** `SW13` is a normal data bit in the 16-bit guess. It is not reset. Hardware reset is `BTN_U`; submit is `BTN_C`.

### Program the game

1. Set `BlackBox_Top` as **Design Top**.
2. After changing the top, reset or rerun synthesis and implementation as required.
3. Generate a new bitstream.
4. Program the Basys 3 through Hardware Manager.
5. Press `BTN_U` briefly.

The startup display should show approximately `COdE`. The initial LEDs should show `0x1800`: eight attempts in bits 11:8 and the Stage 1 indicator in bit 12.

### Incorrect guess feedback

1. Set the 16-bit guess using `SW15:0`.
2. Allow the switches to stabilize.
3. Press and hold `BTN_C` for approximately 50–100 ms, then release it.
4. Wait for feedback before submitting another guess.

After an incorrect guess, the display briefly shows `FAIL`, then `HInt`.

The lower eight LEDs encode the clue for each hexadecimal nibble:

| Clue | Meaning |
|---|---|
| `00` | The nibble is correct. |
| `01` | The guessed nibble is too low. |
| `10` | The guessed nibble is too high. |

LEDs 11:8 show the remaining attempts. The switch input is synchronized on the 100 MHz input side, so stabilize DIP switches before pressing `BTN_C`.

### Stage 1

The Stage 1 secret is:

```text
0x27C5
```

Turn ON:

```text
SW0, SW2, SW6, SW7, SW8, SW9, SW10, SW13
```

Leave all other switches OFF, then press and release `BTN_C`.

Expected: LEDs show `0x2800` and the seven-segment display shows approximately `PH-2`.

### Stage 2

The existing `XORI` instruction transforms the first secret using `0x05A5`:

```text
0x27C5 XOR 0x05A5 = 0x2260
```

The Stage 2 secret is `0x2260`.

Turn ON:

```text
SW5, SW6, SW9, SW13
```

Leave all other switches OFF, then press and release `BTN_C`.

Expected:
- Display shows `OPEn`.
- `LED15` turns ON.
- LEDs 7:0 perform an assembly-generated success sweep.
- The LEDs eventually settle at `0xFFFF`.

The success sequence is paced by assembly delay loops.

---

## Lockdown alarm

Eight incorrect guesses trigger lockdown. The seven-segment display shows approximately `LOC`, and the LEDs repeat this twelve-frame visual alarm:

| Frame | LED pattern |
|---:|---|
| 1 | `FFFF` |
| 2 | `0000` |
| 3 | `AAAA` |
| 4 | `5555` |
| 5 | `F0F0` |
| 6 | `0F0F` |
| 7 | `FFFF` |
| 8 | `0000` |
| 9 | `FF00` |
| 10 | `00FF` |
| 11 | `C3C3` |
| 12 | `3C3C` |

The sequence repeats until `BTN_U` is pressed.

This is a **visual alarm only**, not an audible alarm. Each LED frame is written by the CPU using `SW`; assembly delay loops control the frame timing. No separate hardware animation counter or LED-delay module was added for the alarm.

### Hardware lockdown test

1. Reset with `BTN_U`.
2. Set all switches ON (`0xFFFF`).
3. Press and release `BTN_C` once.
4. Wait for feedback, then repeat until eight incorrect guesses have been submitted.
5. Confirm `LOC` and the repeating LED patterns.
6. Press `BTN_U` to restart.

See `Docs/FINAL_FPGA_TEST_PLAN.md` for the complete procedure.

---

## 1 MHz requirement

The course project requires a 1 MHz processor clock.

The recommended default design uses the 100 MHz Basys 3 oscillator and generates one CPU instruction-enable pulse every 100 board-clock cycles:

```text
100 MHz / 100 = 1 MHz
```

This provides an **effective 1 MHz instruction execution rate**, not a separate physical 1 MHz clock net.

An optional literal 1 MHz clock variant is included, but it requires separate Vivado timing, clock-routing, and clock-domain-crossing verification. Use it only if the instructor requires a physical 1 MHz processor clock rather than a 1 MHz instruction-enable rate.

Game delays, the success sweep, and lockdown timing are generated by assembly software loops. Button debouncing and seven-segment refresh are separate peripheral functions. Read `Docs/CLOCK_REQUIREMENT.md` before choosing which implementation to demonstrate.

---

## Build and reference checks

To rebuild assembly ROM images and run the independent reference model, use Python 3, LLVM Clang with an RV32 target, and `llvm-objcopy`.

From the repository root:

```bash
python Tools/build_programs.py
python Tools/reference_rv32.py
```

The generated instruction-memory files use the `*_words.mem` naming convention. Add these files to Vivado as Memory Initialization Files.

The Python reference model checks instruction-level behavior. It does **not** replace Vivado simulation, synthesis, timing analysis, or physical FPGA testing.

---

## Implementation reports

After selecting the top-level design you intend to demonstrate:

1. Run synthesis.
2. Run implementation.
3. Open the synthesized design and generate **Report Utilization**.
4. Open the implemented design and generate **Report Timing Summary**.
5. Generate **Report Power** if power results are required.
6. Save the actual reports and include measured values in the course report.

Record:

| Report | Values to include |
|---|---|
| Utilization | LUTs, flip-flops, block RAM, DSPs, and I/O usage. |
| Timing | WNS, TNS, WHS, THS, clock constraints, and unconstrained paths. |
| Power | Total on-chip power, dynamic power, and static power. |

`Tools/report_after_implementation.tcl` can generate the supplied text reports after implementation.

**Do not invent or estimate these values.** Use results from the actual Vivado run for the final design and constraints.

---

## Verification checklist

This release remains a **verification candidate** until the following checks are completed:

- [ ] `tb_InstructionExtensions` passes in Vivado XSIM.
- [ ] `tb_Lab10Countdown` passes in Vivado XSIM.
- [ ] `tb_BlackBox` passes in Vivado XSIM.
- [ ] `tb_LockdownAlarm` passes in Vivado XSIM.
- [ ] `tb_1MHzEnable` passes in Vivado XSIM.
- [ ] `Lab10_Top` is programmed and the countdown is observed on the Basys 3.
- [ ] `ISATest_Top` is programmed and the `0x1001` success indication is observed.
- [ ] `BlackBox_Top` is programmed and both security stages are demonstrated.
- [ ] Eight incorrect guesses trigger the twelve-frame lockdown alarm.
- [ ] `BTN_U` exits lockdown and restarts the game.
- [ ] Actual utilization, timing, and power reports are saved.
- [ ] Final demo video and report evidence are added to the repository.

The final normal-game RTL has not yet been verified on the physical board in this release. In particular, retest the earlier `0x2000` clue inconsistency with the updated switch synchronizer and regression test.

---

## Team

**Course:** Computer Architecture  
**Instructor:** Professor Hussain Pervez

| Student | Student ID |
|---|---:|
| Arsalan Rashid | 12008 |
| Abdullah Rasool | 11014 |
| Wasay Ali | 11538 |

---

## Academic project note

This repository contains the RTL, assembly source, memory initialization files, testbenches, constraints, and supporting documentation for a Computer Architecture course project. Simulation, synthesis, timing, power, and hardware results should be reported only after they have been run and observed using the actual tools and FPGA board.
