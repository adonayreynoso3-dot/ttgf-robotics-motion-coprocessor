import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles

@cocotb.test()
async def test_project(dut):
    dut._log.info("Start Robotics Coprocessor Test")

    # 10 MHz clock (100 ns period)
    clock = Clock(dut.clk, 100, units="ns")
    cocotb.start_soon(clock.start())

    # Reset
    dut.ena.value = 1
    dut.ui_in.value = 0
    dut.uio_in.value = 0
    dut.rst_n.value = 0
    await ClockCycles(dut.clk, 10)
    dut.rst_n.value = 1
    await ClockCycles(dut.clk, 5)

    # Load speed = 8 (50% duty), dir = 1 (bit 6 = 1), load = 1 (bit 7 = 1) -> 0b11001000 = 0xC8
    dut.ui_in.value = 0xC8
    await ClockCycles(dut.clk, 2)
    dut.ui_in.value = 0x48  # Release load strobe, keep dir = 1
    await ClockCycles(dut.clk, 20)

    # Simulate 3 quadrature encoder pulses (Channel A = bit 4, Channel B = bit 5)
    for _ in range(3):
        dut.ui_in.value = 0x58  # A=1, B=0 (rising edge on A while B=0 -> increment)
        await ClockCycles(dut.clk, 4)
        dut.ui_in.value = 0x48  # A=0, B=0
        await ClockCycles(dut.clk, 4)

    # Verify encoder counter incremented to 3 on uio_out
    assert int(dut.uio_out.value) == 3, f"Expected encoder count 3, got {int(dut.uio_out.value)}"
    dut._log.info("Test passed successfully!")
