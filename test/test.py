# SPDX-FileCopyrightText: © 2024 Tiny Tapeout
# SPDX-License-Identifier: Apache-2.0

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles, FallingEdge, RisingEdge, Timer


def decode_rgb(value):
    red = (((value >> 0) & 1) << 1) | ((value >> 4) & 1)
    green = (((value >> 1) & 1) << 1) | ((value >> 5) & 1)
    blue = (((value >> 2) & 1) << 1) | ((value >> 6) & 1)
    return red, green, blue


@cocotb.test()
async def test_video_timing_and_blanking(dut):
    clock = Clock(dut.clk, 40, unit="ns")
    dut.ena.value = 1
    dut.ui_in.value = 0
    dut.uio_in.value = 0
    dut.rst_n.value = 0
    cocotb.start_soon(clock.start())

    await ClockCycles(dut.clk, 2)
    await FallingEdge(dut.clk)
    dut.rst_n.value = 1

    hsync_low_cycles = []
    for cycle in range(1600):
        await RisingEdge(dut.clk)
        await Timer(1, unit="ns")
        output = int(dut.uo_out.value)
        x = cycle % 800

        if cycle < 4:
            assert decode_rgb(output) == (3, 3, 3), "Expected white border at line start"

        if 640 <= x < 800:
            assert decode_rgb(output) == (0, 0, 0), f"Pixel {x} in horizontal blanking was not black"

        expected_hsync_n = not (656 <= x < 752)
        assert ((output >> 7) & 1) == expected_hsync_n, f"Incorrect HSYNC at cycle {cycle}"
        if not ((output >> 7) & 1):
            hsync_low_cycles.append(cycle)

    expected_low_cycles = list(range(656, 752)) + list(range(1456, 1552))
    assert hsync_low_cycles == expected_low_cycles
