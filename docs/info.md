<!---

This file is used to generate your project datasheet. Please fill in the information below and delete any unused
sections.

You can also include images in this folder and reference them in the markdown. Each image must be less than
512 kb in size, and the combined size of all images must be less than 1 MB.
-->

## How it works

PIXEL generates 640x480 video at 60 Hz using the VESA timing
intervals and a 25.175 MHz pixel clock. It outputs RGB222 pixels with a white
four-pixel border, a static palette test grid when `ui[0]` is high, and
animated diagonal stripes otherwise. Pixels are forced black outside the
active display area.

## How to test

Connect the `uo` pins to a Tiny VGA Pmod: `uo[0..2]` are R1/G1/B1,
`uo[3]` is VSYNC, `uo[4..6]` are R0/G0/B0, and `uo[7]` is HSYNC. The
`ui[0]` input selects the static demo mode. `uio[4]` provides a one-cycle
VBLANK_IRQ pulse at the start of vertical blanking.

## External hardware

Tiny VGA Pmod and a 25.175 MHz pixel clock.
