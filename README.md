# Robotics Hardware PWM & Quadrature Encoder Coprocessor (ASIC)

[![GDS](https://github.com/adonayreynoso3-dot/ttgf-robotics-motion-coprocessor/actions/workflows/gds.yaml/badge.svg)](https://github.com/adonayreynoso3-dot/ttgf-robotics-motion-coprocessor/actions/workflows/gds.yaml)
[![Test](https://github.com/adonayreynoso3-dot/ttgf-robotics-motion-coprocessor/actions/workflows/test.yaml/badge.svg)](https://github.com/adonayreynoso3-dot/ttgf-robotics-motion-coprocessor/actions/workflows/test.yaml)
[![Docs](https://github.com/adonayreynoso3-dot/ttgf-robotics-motion-coprocessor/actions/workflows/docs.yaml/badge.svg)](https://github.com/adonayreynoso3-dot/ttgf-robotics-motion-coprocessor/actions/workflows/docs.yaml)

## Overview
A dedicated **ASIC Hardware Motion Coprocessor** designed in Verilog RTL and hardened to GDSII via the **Tiny Tapeout / OpenLane** flow on GlobalFoundries silicon for the **IEEE Open Silicon Bootcamp 2026**. 

The macro offloads real-time actuator control and high-speed quadrature encoder decoding from a host microcontroller (ESP32, RP2040, or STM32), eliminating software interrupt latency in closed-loop robotics applications.

## Silicon Specifications
* **Top Module:** `tt_um_robot_motion_ctrl`
* **Footprint:** 1x1 Tiny Tapeout Tile (~340 × 160 µm)
* **System Clock:** 10 MHz (`100 ns` period)
* **Verification:** Cocotb RTL + Gate-Level Simulation (`gl_test`) + Foundry DRC/LVS (`precheck`)

## Internal Architecture
1. **Latched Setpoint Register:** Captures a 4-bit target speed (`ui_in[3:0]`) and direction command (`ui_in[6]`) on the rising edge of `LOAD_STROBE` (`ui_in[7]`).
2. **8-Bit Hardware PWM Generator:** Scales the 4-bit setpoint across a 256-step counter to drive a glitch-free PWM signal (`uo_out[0]`) and complementary H-bridge direction pins (`uo_out[1]`, `uo_out[2]`).
3. **Quadrature Encoder Decoder:** Two-stage flip-flop synchronizer on Channels A and B (`ui_in[4]`, `ui_in[5]`) with rising-edge phase detection to update an 8-bit real-time position counter (`uio_out[7:0]`) and rotation flag (`uo_out[3]`).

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

## Interactive 3D Silicon Viewer
Explore the synthesized standard cells and metal routing layers directly in your browser:  
**[View 3D GDSII Layout](https://adonayreynoso3-dot.github.io/ttgf-robotics-motion-coprocessor/)**
