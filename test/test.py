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


async def wait_pixel_clocks(dut, count):
    for _ in range(count):
        await RisingEdge(dut.clk)
        await FallingEdge(dut.clk)


async def spi_write(dut, addr, data):
    dut.uio_in.value = 0
    word = (addr << 8) | data
    for bit_index in range(15, -1, -1):
        mosi = (word >> bit_index) & 1
        dut.uio_in.value = mosi << 1
        await wait_pixel_clocks(dut, 4)
        dut.uio_in.value = (mosi << 1) | (1 << 3)
        await wait_pixel_clocks(dut, 4)

    dut.uio_in.value = 1
    await wait_pixel_clocks(dut, 4)
    return 132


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


@cocotb.test()
async def test_spi_host_control(dut):
    clock = Clock(dut.clk, 40, unit="ns")
    cocotb.start_soon(clock.start())

    await FallingEdge(dut.clk)
    dut.ena.value = 1
    dut.ui_in.value = 0b0000_1000
    dut.uio_in.value = 0b0000_0001
    dut.rst_n.value = 0

    await ClockCycles(dut.clk, 5)
    await FallingEdge(dut.clk)
    assert int(dut.uo_out.value) == 0x88, "Expected reset output 0x88"
    dut.rst_n.value = 1

    clock_idx = 0
    commands = (
        (0x10, 0x03),
        (0x00, 120),
        (0x01, 8),
        (0x02, 0x80),
        (0x03, 0x30),
        (0x1F, 0x01),
    )
    for addr, data in commands:
        clock_idx += await spi_write(dut, addr, data)

    while clock_idx < 8 * 800:
        await RisingEdge(dut.clk)
        await FallingEdge(dut.clk)
        clock_idx += 1

    for x in range(800):
        await RisingEdge(dut.clk)
        await FallingEdge(dut.clk)
        output = int(dut.uo_out.value)
        rgb = decode_rgb(output)

        if 52 <= x <= 59:
            assert rgb == (0, 0, 0), f"Old Rocket position was not black at x={x}"
        elif 120 <= x <= 131 or 140 <= x <= 151:
            assert rgb == (0, 0, 0), f"Transparent new Rocket pixel was not black at x={x}"
        elif 132 <= x <= 139:
            assert rgb == (3, 0, 0), f"New Rocket nose was not red at x={x}"
