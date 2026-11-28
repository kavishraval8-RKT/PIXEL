# PIXEL — Racing-the-Beam 2D Graphics ASIC

PIXEL is a synthesizable Verilog graphics engine for Tiny Tapeout. It generates
640×480 RGB222 video directly from the live raster counters, composites four
hardware sprites without a framebuffer, and accepts sprite and background
updates over an oversampled SPI Mode 0 interface.

The design is intended to work in two configurations:

- **Standalone demo:** four bouncing sprites and a selectable background.
- **Host controlled:** an external CPU, such as
  [`ZERO`](https://github.com/kavishraval8-RKT/ZERO), writes sprite state over
  SPI and commits updates atomically.

| Target | Value |
| :--- | :--- |
| RTL top | `tt_um_kavish_pixel_gpu` |
| Language | Verilog |
| Video | 640×480, RGB222, VESA-style 60 Hz timing |
| Pixel clock | 25.175 MHz |
| Current Tiny Tapeout footprint | 2×2 tiles |
| PDK target | SkyWater 130 nm (`sky130A`) |

> **Implementation status:** 2×2 is the current physical-design target. The
> final placement, hardening, and signoff status should be taken from the
> latest GitHub Actions run; this README does not claim that a pending run has
> passed.

---

## Contents

- [Architecture](#architecture)
- [Raster Timing](#raster-timing)
- [Pixel Pipeline](#pixel-pipeline)
- [SPI Protocol](#spi-protocol)
- [GPU Register Map](#gpu-register-map)
- [Operating Modes](#operating-modes)
- [Pins](#pins)
- [Verification](#verification)
- [Sky130 Area and Tile History](#sky130-area-and-tile-history)
- [Further Work](#further-work)
- [License](#license)

---

## Architecture

```mermaid
flowchart LR
    HOST["External host CPU"]
    SPI["spi_cmd_rx.v<br/>SPI synchronizers + 16-bit receiver"]
    REGS["gpu_regs.v<br/>Shadow and active banks"]
    DEMO["project.v<br/>VBlank demo animation"]
    SELECT{"Host mode<br/>ui_in[3]"}
    VGA["vga_sync.v<br/>Raster counters and sync"]
    PIPE["pixel_pipe.v<br/>Background + 4-sprite compositor"]
    ROM["sprite_rom.v<br/>Four 8×8 glyphs"]
    PINS["Registered RGB222 + sync<br/>uo_out[7:0]"]
    STATUS["VBlank status<br/>uio_out[5:4]"]

    HOST -->|"CS_N, MOSI, SCK"| SPI
    SPI -->|"cmd_valid, address, data"| REGS
    REGS -->|"Active descriptors"| SELECT
    DEMO -->|"Demo descriptors"| SELECT
    SELECT --> PIPE
    VGA -->|"x, y, video_active"| PIPE
    VGA -->|"vblank_start"| REGS
    VGA -->|"vblank_start"| DEMO
    VGA -->|"hsync_n, vsync_n"| PINS
    PIPE -->|"RGB"| PINS
    ROM <--> PIPE
    VGA --> STATUS
```

| Source | Responsibility |
| :--- | :--- |
| [`src/project.v`](src/project.v) | Tiny Tapeout top level, demo animation, host/demo mux, and registered output pins |
| [`src/vga_sync.v`](src/vga_sync.v) | Raster counters, active-video flag, sync signals, and VBlank-start pulse |
| [`src/pixel_pipe.v`](src/pixel_pipe.v) | Background generation, parallel sprite evaluation, and RGB priority selection |
| [`src/sprite_rom.v`](src/sprite_rom.v) | Combinational 8×8 monochrome glyph ROM |
| [`src/spi_cmd_rx.v`](src/spi_cmd_rx.v) | Synchronized, oversampled SPI Mode 0 write receiver |
| [`src/gpu_regs.v`](src/gpu_regs.v) | Shadow/active control registers and commit handling |

### Data path

The VGA timing generator presents the current raster coordinate to the
combinational pixel pipeline. The selected demo or host descriptors feed four
parallel sprite evaluators. A single output register bank then captures the
RGB result and both sync signals together, preserving their cycle alignment at
the Tiny VGA Pmod pins.

There is no framebuffer or external video memory. Pixel color is computed
when the raster reaches each coordinate.

---

## Raster Timing

`vga_sync.v` uses the following 640×480 timing intervals:

| Axis | Active video | Front porch | Sync (active low) | Back porch | Total |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Horizontal | 0–639 (640 px) | 640–655 (16 px) | 656–751 (96 px) | 752–799 (48 px) | 800 clocks |
| Vertical | 0–479 (480 lines) | 480–489 (10 lines) | 490–491 (2 lines) | 492–524 (33 lines) | 525 lines |

The raster has 800 × 525 = 420,000 pixel clocks per frame. At 25.175 MHz:

```text
Horizontal frequency = 25.175 MHz / 800       = 31.46875 kHz
Frame frequency      = 25.175 MHz / 420,000   ≈ 59.9405 Hz
Pixel-clock period   = 1 / 25.175 MHz         ≈ 39.722 ns
```

This is the standard nominal 640×480-at-60-Hz timing; the exact refresh rate
from the specified clock and totals is approximately 59.94 Hz.

- `video_active` is high only for `x < 640` and `y < 480`.
- `hsync_n` is low for 96 clocks at horizontal counts 656–751.
- `vsync_n` is low for lines 490–491.
- `vblank_start` is a one-clock pulse at `(x=0, y=480)`.
- `vblank_active`, exported on `uio[5]`, is high for `y >= 480` (45 lines).

The VBlank interval is 45 × 800 = 36,000 pixel clocks, or approximately
1.43 ms at the target clock.

---

## Pixel Pipeline

### Backgrounds and border

Every active pixel first checks the 4-pixel white frame:

```text
x < 4 || x >= 636 || y < 4 || y >= 476  ->  RGB = (3, 3, 3)
```

Otherwise the selected background is:

| `bg_mode` | Background |
| :---: | :--- |
| `00` | Black with dark-blue grid lines at 32-pixel intervals |
| `01` | Animated diagonal RGB222 stripes |
| `10` | Static 64-color RGB222 calibration pattern; sprites are suppressed |
| `11` | Solid black |

All pixels outside active video are forced to black, including horizontal and
vertical blanking.

In the standalone demo, `ui_in[1:0]` selects the background and `ui_in[2]`
freezes the demo sprite positions. In host mode, the background comes from the
host register file instead.

### Sprites

PIXEL evaluates four 32×32 screen-space sprites in parallel. Each sprite
scales an 8×8 glyph by four using offset bit slices; no multiplier is needed.
The ROM's most-significant row bit is the leftmost glyph pixel.

```mermaid
flowchart LR
    XY["Raster x, y"] --> BOX["Four parallel 32×32<br/>bounding-box checks"]
    BOX --> OFFSET["Local dx, dy"]
    OFFSET --> SCALE["Glyph coordinate<br/>dx[4:2], dy[4:2]"]
    SCALE --> ROM["8×8 glyph row lookup"]
    ROM --> HIT["Transparent pixel test"]
    HIT --> PRIORITY["Sprite 0 > 1 > 2 > 3"]
    BG["Selected background"] --> PRIORITY
    PRIORITY --> RGB["RGB222 output"]
```

Glyphs are Rocket (`0`), Alien (`1`), Star/Diamond (`2`), and Heart (`3`).
Zero-valued glyph pixels are transparent. Where sprites overlap, the lower
sprite number has priority. The palette-calibration background (`bg_mode=10`)
suppresses all sprites.

The reset descriptors are:

| Sprite | Position `(x, y)` | Glyph | RGB222 color |
| :---: | :---: | :--- | :--- |
| 0 | `(40, 4)` | Rocket | Cyan `(0, 3, 3)` |
| 1 | `(200, 120)` | Alien | Green `(0, 3, 0)` |
| 2 | `(420, 240)` | Star | Yellow `(3, 3, 0)` |
| 3 | `(520, 360)` | Heart | Red `(3, 0, 0)` |

In standalone mode the four sprites move by one or two pixels per frame and
bounce within top-left coordinate bounds `x=4..604`, `y=4..444`. Set
`ui_in[2]` high to freeze them at their current positions.

---

## SPI Protocol

The SPI receiver uses `clk` as its only internal clock. `CS_N`, `MOSI`, and
`SCK` are synchronized into that domain; the receiver detects synchronized
SCK rising edges rather than clocking internal logic directly from the external
SPI clock.

The host interface is **SPI Mode 0** (`CPOL=0`, `CPHA=0`), MSB-first, with
16-bit write frames. `CS_N` is active low. Each frame contains an 8-bit
register address followed by an 8-bit data value:

```text
SCK idle:  low
Sample:    rising edge

Bit index:  15                 8  7                  0
            +-------------------+--------------------+
            | cmd_addr[7:0]     | cmd_data[7:0]      |
            +-------------------+--------------------+
              address MSB first   data MSB first
```

Keep MOSI stable around each rising SCK edge. The testbench holds each SCK
phase for four pixel-clock cycles; this is a conservative reference cadence
for the oversampled interface. There is no MISO response path.

After the 16th detected rising edge, `cmd_valid` pulses for one pixel-clock
cycle with `cmd_addr` and `cmd_data`. A transaction shorter than 16 bits is
discarded when `CS_N` returns high. Multiple 16-bit frames can be clocked
while chip select remains low.

---

## GPU Register Map

Each sprite occupies four byte addresses, with `N` in `0..3` and
`base = 0x00 + 4*N`.

| Address | Register | Data layout | Reset value / meaning |
| :--- | :--- | :--- | :--- |
| `base + 0` | `SPn_X_LO` | `[7:0] = x[7:0]` | Low X coordinate byte |
| `base + 1` | `SPn_Y_LO` | `[7:0] = y[7:0]` | Low Y coordinate byte |
| `base + 2` | `SPn_ATTR` | `[7] = en`, `[5:4] = glyph`, `[3:2] = y[9:8]`, `[1:0] = x[9:8]` | Enabled, glyph `N`, upper coordinate bits zero |
| `base + 3` | `SPn_COLOR` | `[5:0] = {R[1:0], G[1:0], B[1:0]}` | Per-sprite RGB222 color |
| `0x10` | `GPU_CTRL` | `[1:0] = bg_mode` | `00` |
| `0x1F` | `GPU_COMMIT` | `[0] = 0`: defer; `[0] = 1`: immediate | No pending commit |

The reset positions are `(40,4)`, `(200,120)`, `(420,240)`, and `(520,360)`.
The corresponding colors are Cyan, Green, Yellow, and Red.

### Shadow and active banks

SPI writes update the shadow bank only. The renderer continues using the
active bank until a commit:

- Write `0x00` to `GPU_COMMIT` to set `commit_pending`. The complete shadow
  bank is copied to the active bank on the next `vblank_start`.
- Write `0x01` to `GPU_COMMIT` to copy the complete bank immediately. This is
  useful for bring-up; a VBlank commit is preferable when changing visible
  graphics without mid-frame tearing.

### Example host update

The following writes set a black background and make Sprite 0 a red Rocket at
`(120,8)`. The last command commits immediately; use `0x00` instead of `0x01`
for a commit at the next VBlank.

| SPI frame | Operation |
| :--- | :--- |
| `10 03` | Set host background mode to solid black |
| `00 78` | Set Sprite 0 X low byte to 120 |
| `01 08` | Set Sprite 0 Y low byte to 8 |
| `02 80` | Enable Sprite 0, select Rocket, set upper coordinate bits to zero |
| `03 30` | Set Sprite 0 color to red (`R=3, G=0, B=0`) |
| `1F 01` | Immediately copy the shadow bank to the active bank |

Send each pair as one 16-bit MSB-first frame: address byte first, data byte
second.

---

## Operating Modes

`ui_in[3]` selects the source of the renderer's descriptors:

| `ui_in[3]` | Renderer control |
| :---: | :--- |
| `0` | Standalone demo sprites; `ui_in[1:0]` selects background and `ui_in[2]` freezes animation |
| `1` | Active sprite descriptors and background mode from `gpu_regs`; SPI host control |

Standalone examples (`ui_in[3:0]`):

| Value | Result |
| :---: | :--- |
| `0000` | Animated sprites over the deep-space grid |
| `0001` | Animated sprites over diagonal stripes |
| `0010` | Static palette calibration pattern; sprites suppressed |
| `0011` | Animated sprites over solid black |
| `0111` | Frozen sprites over solid black |

In host mode the background selector comes from `GPU_CTRL`, not `ui_in[1:0]`.
The active host registers reset to the same descriptors as the demo.

---

## Pins

### Tiny VGA Pmod (`uo_out`)

| Pin | Signal | Meaning |
| :--- | :--- | :--- |
| `uo_out[0]` | `R1` | Red channel bit 1 |
| `uo_out[1]` | `G1` | Green channel bit 1 |
| `uo_out[2]` | `B1` | Blue channel bit 1 |
| `uo_out[3]` | `VSYNC` | Active-low vertical sync |
| `uo_out[4]` | `R0` | Red channel bit 0 |
| `uo_out[5]` | `G0` | Green channel bit 0 |
| `uo_out[6]` | `B0` | Blue channel bit 0 |
| `uo_out[7]` | `HSYNC` | Active-low horizontal sync |

### Host and status pins

| Pin | Direction | Signal | Meaning |
| :--- | :---: | :--- | :--- |
| `ui_in[1:0]` | In | `BG_MODE[1:0]` | Demo background selector |
| `ui_in[2]` | In | `FREEZE_DEMO` | Freeze standalone sprite motion |
| `ui_in[3]` | In | `HOST_MODE` | Select host-controlled descriptors |
| `uio_in[0]` | In | `SPI_CS_N` | Active-low chip select |
| `uio_in[1]` | In | `SPI_MOSI` | SPI master-out, slave-in |
| `uio_in[3]` | In | `SPI_SCK` | SPI Mode 0 serial clock |
| `uio_out[4]` | Out | `VBLANK_IRQ` | One-clock pulse at VBlank start |
| `uio_out[5]` | Out | `VBLANK_ACTIVE` | High when `y >= 480` |

`uio[2]` and the unused bidirectional pins are not used by this design.

---

## Verification

The Cocotb suite in [`test/test.py`](test/test.py) covers both the demo and
host-controlled behavior:

- **Video and demo regression:** checks reset output, horizontal blanking,
  active-low HSYNC timing, sprite transparency, and scaled Rocket pixels.
- **SPI host control:** sends public-pin SPI frames, commits a new Sprite 0
  position and color, then checks the rendered pixels at scanline 8.

The testbench uses the top-level interface and samples outputs on falling
clock edges, allowing flip-flop outputs to settle before assertions. The
project's GitHub Actions are the authoritative location for current RTL,
gate-level, and hardening results.

To run the RTL Cocotb tests in an environment configured with the Tiny Tapeout
test dependencies:

```sh
cd test
make -B
```

For gate-level simulation, follow [`test/README.md`](test/README.md) to provide
the generated netlist and required Sky130 environment.

---

## Sky130 Area and Tile History

The design has grown from a timing generator to a four-sprite renderer and a
host-programmable GPU. Tile sizing has been increased in response to reported
placement capacity failures:

| Milestone | Added logic | Tile target | Reported physical result |
| :--- | :--- | :---: | :--- |
| M1 — Timing core | Raster timing and RGB222 pattern generation | `1×1` | Initial compact baseline |
| M2 — Sprite engine | Four parallel sprite evaluators, glyph ROM, demo animation | `1×1` → `1×2` | `1×1` reported uniform-density overflow (`GPL-1015`) and detailed-placement failure (`DPL-0036`); target increased to `1×2` |
| M3 — Host control | SPI receiver and shadow/active register banks | `1×2` → `2×2` | `1×2` reported detailed-placement failure during `OpenROAD.CTS`; current target increased to `2×2` |

The current tile declaration is `2×2` in [`info.yaml`](info.yaml). Final
utilization, wire length, DRC/LVS, and gate-level status are intentionally not
filled in here; use the corresponding GitHub Actions artifacts rather than
unverified or stale figures.

---

## Further Work

- Connect a `ZERO` SPI master to PIXEL for system-level CPU/GPU co-simulation.
- Explore writable sprite RAM or a background tilemap.
- Investigate richer raster effects or fixed-point geometry while preserving
  the real-time pixel deadline.

---

## License

PIXEL is released under the Apache-2.0 license. See [`LICENSE`](LICENSE).
