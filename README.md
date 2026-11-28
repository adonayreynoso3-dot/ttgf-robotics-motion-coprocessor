# Robotics Hardware PWM & Quadrature Encoder Coprocessor (ASIC)

[![GDS](https://github.com/adonayreynoso3-dot/ttgf-robotics-motion-coprocessor/actions/workflows/gds.yaml/badge.svg)](https://github.com/adonayreynoso3-dot/ttgf-robotics-motion-coprocessor/actions/workflows/gds.yaml)
[![Test](https://github.com/adonayreynoso3-dot/ttgf-robotics-motion-coprocessor/actions/workflows/test.yaml/badge.svg)](https://github.com/adonayreynoso3-dot/ttgf-robotics-motion-coprocessor/actions/workflows/test.yaml)
[![Docs](https://github.com/adonayreynoso3-dot/ttgf-robotics-motion-coprocessor/actions/workflows/docs.yaml/badge.svg)](https://github.com/adonayreynoso3-dot/ttgf-robotics-motion-coprocessor/actions/workflows/docs.yaml)

## Overview
A dedicated **ASIC Hardware Motion Coprocessor** designed in Verilog RTL and hardened to GDSII via the **Tiny Tapeout / OpenLane** flow on GlobalFoundries silicon (**Tiny Tapeout GF 26c Shuttle**) for the **IEEE Open Silicon Bootcamp 2026**.

The macro offloads real-time DC motor actuation and high-speed quadrature encoder decoding from a host microcontroller (ESP32, RP2040, or STM32), eliminating interrupt latency and PWM jitter in closed-loop robotics applications.

---

## Silicon & Shuttle Specifications
* **Target Shuttle:** Tiny Tapeout GF 26c (GlobalFoundries)
* **Top Module:** `tt_um_robot_motion_ctrl`
* **Footprint:** 1×1 Tiny Tapeout Tile (~340 × 160 µm)
* **System Clock:** 10 MHz (`100 ns` period)
* **Verification Signoff:**
  * RTL Functional Simulation (`cocotb` + Questa/ModelSim)
  * Gate-Level Simulation (`gl_test`)
  * Foundry DRC/LVS & Precheck (`precheck` clean)

---

## Hardware Architecture
1. **Latched Setpoint Register:** Captures a 4-bit target speed (`ui_in[3:0]`) and direction command (`ui_in[6]`) on the rising edge of `LOAD_STROBE` (`ui_in[7]`), preventing combinational glitches during bus transitions.
2. **8-Bit Hardware PWM Generator:** Scales the 4-bit setpoint (`0..15` $\rightarrow$ `0..255` via bit replication) across a free-running 8-bit counter to drive a glitch-free PWM signal (`uo_out[0]`) and complementary H-bridge direction pins (`uo_out[1]`, `uo_out[2]`).
3. **Quadrature Encoder Decoder:** Two-stage flip-flop synchronizer on Channels A and B (`ui_in[4]`, `ui_in[5]`) to prevent metastability, coupled with rising-edge phase detection to update an 8-bit real-time position counter (`uio_out[7:0]`) and rotation flag (`uo_out[3]`).

---

## Pinout Allocation

| Pin | Direction | Signal Name | Description |
| :--- | :---: | :--- | :--- |
| `ui_in[3:0]` | Input | `SPEED_BIT[3:0]` | 4-bit PWM duty cycle target (`0` to `15`) |
| `ui_in[4]` | Input | `ENCODER_CH_A` | Quadrature encoder phase A |
| `ui_in[5]` | Input | `ENCODER_CH_B` | Quadrature encoder phase B |
| `ui_in[6]` | Input | `DIR_CMD` | Target motor direction (`1`: Forward, `0`: Reverse) |
| `ui_in[7]` | Input | `LOAD_STROBE` | Latch enable for speed and direction command |
| `uo_out[0]` | Output | `PWM_OUT` | Hardware PWM drive output to H-Bridge ENA |
| `uo_out[1]` | Output | `HBRIDGE_IN1` | H-Bridge direction control bit 1 |
| `uo_out[2]` | Output | `HBRIDGE_IN2` | H-Bridge complementary direction control bit 2 |
| `uo_out[3]` | Output | `ENC_ACTUAL_DIR` | Decoded physical shaft rotation direction |
| `uo_out[4]` | Output | `MAX_SPEED_FLAG` | High when duty cycle is saturated (`15/15`) |
| `uo_out[7:5]` | Output | `RESERVED` | Tied low (`3'b000`) |
| `uio_out[7:0]` | Output | `ENC_POS[7:0]` | Real-time 8-bit quadrature encoder position counter |

---
## RTL Architecture & Functional Verification (Quartus & Questa)

In addition to the automated `cocotb` and Gate-Level (`gl_test`) CI pipelines, the design was synthesized and verified locally using **Intel Quartus Prime 25.1** and **Questa/ModelSim** (`test/tb_robot_motion_ctrl.v`).

### 1. Synthesized Gate & Register Schematic (Quartus RTL Viewer)
Shows the physical hardware mapping: the 4-bit latched speed register (`duty_target`), two-stage quadrature synchronizers (`enc_a_sync`, `enc_b_sync`), reversible 8-bit position counter (`Add1`/`Add2` + `enc_pos_count`), and 8-bit PWM comparator (`Add0` + `LessThan0`).

![Quartus RTL Viewer Schematic](docs/quartus_rtl_schematic.jpeg)

### 2. Functional Waveform Simulation (Questa Wave @ 10 MHz)
Demonstrates:
* **50% Duty-Cycle PWM (`uo_out[0]`):** Glitch-free modulation over a 25.6 µs period (`256` clock cycles) with complementary H-Bridge direction signals (`uo_out[2:1]`).
* **Quadrature Encoder Decoding (`uio_out[7:0]`):** Real-time hardware counting (`0 → 1 → 2 → 3 → 4 → 3 → 2`) and shaft direction detection (`uo_out[3]`).
* **Max Speed Saturation (`uo_out[4]`):** Asserts `MAX_SPEED_FLAG` when target speed reaches `15/15`.

![Questa Functional Simulation](docs/questa_wave_simulation.jpeg)
## Silicon Bring-Up & Physical Validation (Post-Fabrication)
*Status: Tapeout Submitted to Tiny Tapeout GF 26c Shuttle (Awaiting Packaged IC & Demo Carrier Board).*

Once the fabricated silicon die and Tiny Tapeout carrier board arrive from the foundry, physical hardware validation will be documented here:
- [ ] **Power-On & Clock Bring-Up:** Verify 10 MHz RP2040/RP2350 carrier clock injection and `rst_n` initialization.
- [ ] **Oscilloscope PWM Characterization:** Capture `uo_out[0]` duty-cycle linearity across all 16 speed steps (`0%` to `100%`) and dead-time/complementarity on `uo_out[2:1]`.
- [ ] **Closed-Loop Motor Testbench:** Interface the ASIC PMOD headers with a TB6612FNG H-bridge and a 12V DC gearmotor with quadrature encoder to benchmark hardware pulse counting vs. MCU interrupt latency.
- [ ] **Die & PCB Photographs:** Upload bench setup photos and scope captures.

---

## Interactive 3D Silicon Viewer
Explore the synthesized standard cells and metal routing layers directly in your browser:  
**[View 3D GDSII Layout](https://adonayreynoso3-dot.github.io/ttgf-robotics-motion-coprocessor/)**
