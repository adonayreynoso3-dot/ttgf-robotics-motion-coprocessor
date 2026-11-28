<!---
This file is used to generate your project datasheet. Please fill in the information below and delete any unused
sections.
-->

## How it works

This ASIC macro implements a dedicated **Hardware Motion Coprocessor** designed for embedded robotics applications on GlobalFoundries silicon. It offloads real-time actuator control and sensor feedback from a host microcontroller (such as an ESP32 or Raspberry Pi) through three synchronous hardware blocks operating at 10 MHz:

1. **Latched Command Register:** Captures a 4-bit target duty cycle (`ui_in[3:0]`) and motor rotation direction (`ui_in[6]`) when `LOAD_STROBE` (`ui_in[7]`) is asserted.
2. **8-Bit Hardware PWM Generator:** Scales the 4-bit speed setpoint across a 256-step free-running counter to generate a glitch-free PWM drive signal (`uo_out[0]`) alongside complementary H-bridge direction signals (`uo_out[1]` and `uo_out[2]`).
3. **Quadrature Encoder Decoder:** Uses a two-stage flip-flop synchronizer on Channels A and B (`ui_in[4]` and `ui_in[5]`) to prevent metastability, detects rising edges on Channel A, determines actual shaft rotation direction (`uo_out[3]`), and maintains an 8-bit real-time position counter exposed on `uio_out[7:0]`.

## How to test

1. Assert `rst_n` low for at least 10 clock cycles to reset internal counters and registers, then drive `rst_n` high with `clk` running at 10 MHz.
2. Set `ui_in[3:0]` to the desired speed (e.g., `4'b1000` for ~50% duty cycle) and `ui_in[6]` for direction (`1` = forward, `0` = reverse).
3. Pulse `ui_in[7]` (`LOAD_STROBE`) high for at least one clock cycle to latch the command; observe the modulated waveform on `uo_out[0]` and H-bridge control levels on `uo_out[2:1]`.
4. Apply quadrature square waves to `ui_in[4]` (Channel A) and `ui_in[5]` (Channel B) and verify that the 8-bit position count on `uio_out[7:0]` increments or decrements according to phase lead/lag.

## External hardware

* **H-Bridge Motor Driver (e.g., L298N, TB6612FNG, or DRV8833):** Connect `uo_out[0]` to PWM/ENA, `uo_out[1]` to IN1, and `uo_out[2]` to IN2.
* **DC Gearmotor with Quadrature Encoder:** Connect encoder outputs A and B (level-shifted to chip I/O voltage) to `ui_in[4]` and `ui_in[5]`.
* **Host Microcontroller (ESP32 / RP2040 / STM32):** Drives command pins `ui_in[7:0]` and reads the 8-bit hardware position bus `uio_out[7:0]`.
