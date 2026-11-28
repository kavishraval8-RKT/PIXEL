# SPDX-FileCopyrightText: © 2024 Tiny Tapeout
# SPDX-License-Identifier: Apache-2.0

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles, FallingEdge, RisingEdge


def decode_rgb(value):
    red = (((value >> 0) & 1) << 1) | ((value >> 4) & 1)
    green = (((value >> 1) & 1) << 1) | ((value >> 5) & 1)
    blue = (((value >> 2) & 1) << 1) | ((value >> 6) & 1)
    return red, green, blue


@cocotb.test()
async def test_video_timing_and_blanking(dut):
    clock = Clock(dut.clk, 40, unit="ns")
    cocotb.start_soon(clock.start())

    await FallingEdge(dut.clk)
    dut.ena.value = 1
    dut.ui_in.value = 0b0000_0111
    dut.uio_in.value = 0
    dut.rst_n.value = 0

    await ClockCycles(dut.clk, 5)
    await FallingEdge(dut.clk)
    assert int(dut.uo_out.value) == 0x88, "Expected reset output 0x88"
    dut.rst_n.value = 1

    hsync_low_cycles = []
    for cycle in range(4000):
        await RisingEdge(dut.clk)
        await FallingEdge(dut.clk)
        output = int(dut.uo_out.value)
        x = cycle % 800
        y = cycle // 800

        if y == 0:
            if x < 4 or 636 <= x < 640:
                assert decode_rgb(output) == (3, 3, 3), f"Expected white border at x={x}"

            if 640 <= x < 800:
                assert decode_rgb(output) == (0, 0, 0), f"Pixel {x} in horizontal blanking was not black"

        if y < 2:
            hsync_n = (output >> 7) & 1
            expected_hsync_n = 0 if 656 <= x <= 751 else 1
            assert hsync_n == expected_hsync_n, f"Incorrect HSYNC at x={x}, cycle={cycle}"
            if hsync_n == 0:
                hsync_low_cycles.append(cycle)

        if y == 4:
            rgb = decode_rgb(output)
            if 40 <= x <= 51 or 60 <= x <= 71:
                assert rgb == (0, 0, 0), f"Expected transparent Rocket pixel at x={x}"
            elif 52 <= x <= 59:
                assert rgb == (0, 3, 3), f"Expected Cyan Rocket pixel at x={x}"

    expected_low_cycles = list(range(656, 752)) + list(range(1456, 1552))
    assert hsync_low_cycles == expected_low_cycles
