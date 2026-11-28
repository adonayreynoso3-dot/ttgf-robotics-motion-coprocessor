`timescale 1ns / 1ps

module tb_robot_motion_ctrl;

    // Stimulus signals (chip inputs)
    reg  [7:0] ui_in;
    reg  [7:0] uio_in;
    reg        ena;
    reg        clk;
    reg        rst_n;

    // Observed signals (chip outputs)
    wire [7:0] uo_out;
    wire [7:0] uio_out;
    wire [7:0] uio_oe;

    // Device Under Test (DUT) instantiation
    tt_um_robot_motion_ctrl dut (
        .ui_in   (ui_in),
        .uo_out  (uo_out),
        .uio_in  (uio_in),
        .uio_out (uio_out),
        .uio_oe  (uio_oe),
        .ena     (ena),
        .clk     (clk),
        .rst_n   (rst_n)
    );

    // 10 MHz system clock generator (100 ns period)
    initial begin
        clk = 0;
        forever #50 clk = ~clk;
    end

    // Helper task to simulate one full quadrature encoder pulse
    task send_encoder_pulse(input direction); // 1 = Clockwise (CW), 0 = Counter-Clockwise (CCW)
        begin
            if (direction == 1'b1) begin
                // Phase A leads Phase B (Rising edge on A while B=0)
                ui_in[5] = 1'b0; #200;
                ui_in[4] = 1'b1; #200; // <-- Increments position counter
                ui_in[5] = 1'b1; #200;
                ui_in[4] = 1'b0; #200;
                ui_in[5] = 1'b0; #200;
            end else begin
                // Phase B leads Phase A (Rising edge on A while B=1)
                ui_in[5] = 1'b1; #200;
                ui_in[4] = 1'b1; #200; // <-- Decrements position counter
                ui_in[5] = 1'b0; #200;
                ui_in[4] = 1'b0; #200;
            end
        end
    endtask

    // Main verification sequence
    initial begin
        // VCD waveform dump for GTKWave / Icarus Verilog
        $dumpfile("robot_motion_waves.vcd");
        $dumpvars(0, tb_robot_motion_ctrl);

        // 1. Initialization and active-low reset
        ena    = 1'b1;
        uio_in = 8'd0;
        ui_in  = 8'd0;
        rst_n  = 1'b0;
        #300;
        rst_n  = 1'b1;
        #200;

        // 2. Configure ~50% PWM duty cycle (speed = 8) and Forward direction (dir = 1)
        // ui_in = {load=1, dir=1, enc_b=0, enc_a=0, speed=4'd8} = 8'b1100_1000
        ui_in = 8'b1100_1000;
        #200;
        ui_in[7] = 1'b0; // Release load strobe
        #26000;          // Wait one full PWM period (256 cycles * 100 ns = 25.6 us)

        // 3. Simulate 4 Clockwise (CW) quadrature steps
        repeat (4) send_encoder_pulse(1'b1);
        $display("Position after 4 CW pulses (expected 4): %d", uio_out);

        // 4. Simulate 2 Counter-Clockwise (CCW) quadrature steps
        repeat (2) send_encoder_pulse(1'b0);
        $display("Position after 2 CCW pulses (expected 2): %d", uio_out);

        // 5. Switch to maximum speed (speed = 15) and verify MAX_SPEED_FLAG (uo_out[4])
        ui_in[3:0] = 4'd15;
        ui_in[7]   = 1'b1;
        #200;
        ui_in[7]   = 1'b0;
        #5000;
        $display("Max speed flag uo_out[4] (expected 1): %b", uo_out[4]);

        $finish;
    end

endmodule
