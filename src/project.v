/*
 * Copyright (c) 2026 Robotics Motion Coprocessor
 * SPDX-License-Identifier: Apache-2.0
 */

`default_nettype none

module tt_um_robot_motion_ctrl (
    input  wire [7:0] ui_in,    // Dedicated inputs
    output wire [7:0] uo_out,   // Dedicated outputs
    input  wire [7:0] uio_in,   // IOs: Input path
    output wire [7:0] uio_out,  // IOs: Output path
    output wire [7:0] uio_oe,   // IOs: Enable path (active high: 0=input, 1=output)
    input  wire       ena,      // always 1 when the design is powered, so you can ignore it
    input  wire       clk,      // clock
    input  wire       rst_n     // reset_n - low to reset
);

  // Configure uio pins as outputs to expose the 8-bit encoder position counter
  assign uio_oe  = 8'b11111111;

  // --- INPUT MAPPING ---
  // ui_in[7:0]:
  // [7]   : Load/Latch new PWM duty cycle setpoint (active high)
  // [6]   : Motor direction command (1 = Forward, 0 = Reverse)
  // [5]   : Encoder Channel B
  // [4]   : Encoder Channel A
  // [3:0] : 4-bit PWM Duty Cycle / Speed Target (0 to 15)

  wire       load_cmd = ui_in[7];
  wire       dir_cmd  = ui_in[6];
  wire       enc_b    = ui_in[5];
  wire       enc_a    = ui_in[4];
  wire [3:0] speed_in = ui_in[3:0];

  // --- MODULE 1: LATCHED SETPOINT & DIRECTION ---
  reg [3:0] duty_target;
  reg       motor_dir;

  always @(posedge clk) begin
    if (!rst_n) begin
      duty_target <= 4'd0;
      motor_dir   <= 1'b0;
    end else if (load_cmd) begin
      duty_target <= speed_in;
      motor_dir   <= dir_cmd;
    end
  end

  // --- MODULE 2: 8-BIT HARDWARE PWM GENERATOR ---
  // Scales 4-bit target (0..15) across a 256-step period for smooth motor drive
  reg [7:0] pwm_counter;
  wire [7:0] duty_scaled = {duty_target, duty_target}; // Maps 0..15 to 0..255
  wire pwm_signal = (pwm_counter < duty_scaled) && (duty_target != 4'd0);

  always @(posedge clk) begin
    if (!rst_n) begin
      pwm_counter <= 8'd0;
    end else begin
      pwm_counter <= pwm_counter + 8'd1;
    end
  end

  // --- MODULE 3: QUADRATURE ENCODER DECODER (2-STAGE SYNC + EDGE DETECT) ---
  reg [1:0] enc_a_sync;
  reg [1:0] enc_b_sync;
  reg [7:0] enc_pos_count;
  reg       enc_dir_flag;

  wire enc_a_rise = (enc_a_sync == 2'b01);

  always @(posedge clk) begin
    if (!rst_n) begin
      enc_a_sync    <= 2'b00;
      enc_b_sync    <= 2'b00;
      enc_pos_count <= 8'd0;
      enc_dir_flag  <= 1'b0;
    end else begin
      enc_a_sync <= {enc_a_sync[0], enc_a};
      enc_b_sync <= {enc_b_sync[0], enc_b};

      if (enc_a_rise) begin
        if (enc_b_sync[1] == 1'b0) begin
          enc_pos_count <= enc_pos_count + 8'd1; // Clockwise
          enc_dir_flag  <= 1'b1;
        end else begin
          enc_pos_count <= enc_pos_count - 8'd1; // Counter-clockwise
          enc_dir_flag  <= 1'b0;
        end
      end
    end
  end

  // --- OUTPUT MAPPING ---
  // Dedicated outputs (uo_out): H-Bridge control signals & status flags
  assign uo_out[0] = pwm_signal;                  // PWM output to H-Bridge ENA
  assign uo_out[1] = motor_dir;                   // H-Bridge IN1
  assign uo_out[2] = ~motor_dir;                  // H-Bridge IN2 (complementary)
  assign uo_out[3] = enc_dir_flag;                // Detected real rotation direction
  assign uo_out[4] = (duty_target == 4'd15);      // Max speed saturation flag
  assign uo_out[7:5] = 3'b000;                    // Reserved / Tied low

  // Bidirectional outputs (uio_out): Real-time 8-bit encoder position
  assign uio_out = enc_pos_count;

  // List all unused inputs to prevent synthesis warnings
  wire _unused = &{ena, uio_in, 1'b0};

endmodule
