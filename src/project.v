/*
 * Copyright (c) 2024 Kavish Raval
 * SPDX-License-Identifier: Apache-2.0
 */

`default_nettype none

module tt_um_kavish_pixel_gpu (
    input  wire [7:0] ui_in,
    output reg  [7:0] uo_out,
    input  wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe,
    input  wire       ena,
    input  wire       clk,
    input  wire       rst_n
);

    wire [9:0] x;
    wire [9:0] y;
    wire video_active;
    wire hsync_n;
    wire vsync_n;
    wire vblank_start;

    reg [9:0] frame_cnt;
    wire [7:0] anim_x = x[7:0] + {frame_cnt[5:0], 2'b00};

    reg [1:0] r_next;
    reg [1:0] g_next;
    reg [1:0] b_next;

    vga_sync timing (
        .clk(clk),
        .rst_n(rst_n),
        .x(x),
        .y(y),
        .video_active(video_active),
        .hsync_n(hsync_n),
        .vsync_n(vsync_n),
        .vblank_start(vblank_start)
    );

    always @(posedge clk) begin
        if (!rst_n)
            frame_cnt <= 10'd0;
        else if (vblank_start)
            frame_cnt <= frame_cnt + 10'd1;
    end

    always @* begin
        r_next = 2'b00;
        g_next = 2'b00;
        b_next = 2'b00;

        if (video_active) begin
            if (x < 10'd4 || x >= 10'd636 || y < 10'd4 || y >= 10'd476) begin
                r_next = 2'b11;
                g_next = 2'b11;
                b_next = 2'b11;
            end else if (ui_in[0]) begin
                r_next = x[7:6];
                g_next = y[7:6];
                b_next = {y[8], x[8]};
            end else begin
                r_next = anim_x[7:6];
                g_next = y[7:6];
                b_next = anim_x[6:5] ^ y[6:5];
            end
        end
    end

    always @(posedge clk) begin
        if (!rst_n)
            uo_out <= 8'b1000_1000;
        else
            uo_out <= {hsync_n, b_next[0], g_next[0], r_next[0],
                       vsync_n, b_next[1], g_next[1], r_next[1]};
    end

    assign uio_out = {3'b000, vblank_start, 4'b0000};
    assign uio_oe = 8'b0001_0000;

    wire _unused = &{ena, ui_in[7:1], uio_in, anim_x[4:0], frame_cnt[9:6]};

endmodule

`default_nettype wire
