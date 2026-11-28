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
    wire vblank_active = (y >= 10'd480);

    wire host_mode = ui_in[3];
    wire [7:0] cmd_addr;
    wire [7:0] cmd_data;
    wire cmd_valid;

    reg [9:0] frame_cnt;

    reg [9:0] sp0_x;
    reg [9:0] sp0_y;
    reg signed [2:0] sp0_vx;
    reg signed [2:0] sp0_vy;
    reg [5:0] sp0_color;
    reg [1:0] sp0_glyph;
    reg sp0_en;
    reg [9:0] sp1_x;
    reg [9:0] sp1_y;
    reg signed [2:0] sp1_vx;
    reg signed [2:0] sp1_vy;
    reg [5:0] sp1_color;
    reg [1:0] sp1_glyph;
    reg sp1_en;
    reg [9:0] sp2_x;
    reg [9:0] sp2_y;
    reg signed [2:0] sp2_vx;
    reg signed [2:0] sp2_vy;
    reg [5:0] sp2_color;
    reg [1:0] sp2_glyph;
    reg sp2_en;
    reg [9:0] sp3_x;
    reg [9:0] sp3_y;
    reg signed [2:0] sp3_vx;
    reg signed [2:0] sp3_vy;
    reg [5:0] sp3_color;
    reg [1:0] sp3_glyph;
    reg sp3_en;

    wire signed [10:0] sp0_x_next = $signed({1'b0, sp0_x}) +
                                    $signed({{8{sp0_vx[2]}}, sp0_vx});
    wire signed [10:0] sp0_y_next = $signed({1'b0, sp0_y}) +
                                    $signed({{8{sp0_vy[2]}}, sp0_vy});
    wire signed [10:0] sp1_x_next = $signed({1'b0, sp1_x}) +
                                    $signed({{8{sp1_vx[2]}}, sp1_vx});
    wire signed [10:0] sp1_y_next = $signed({1'b0, sp1_y}) +
                                    $signed({{8{sp1_vy[2]}}, sp1_vy});
    wire signed [10:0] sp2_x_next = $signed({1'b0, sp2_x}) +
                                    $signed({{8{sp2_vx[2]}}, sp2_vx});
    wire signed [10:0] sp2_y_next = $signed({1'b0, sp2_y}) +
                                    $signed({{8{sp2_vy[2]}}, sp2_vy});
    wire signed [10:0] sp3_x_next = $signed({1'b0, sp3_x}) +
                                    $signed({{8{sp3_vx[2]}}, sp3_vx});
    wire signed [10:0] sp3_y_next = $signed({1'b0, sp3_y}) +
                                    $signed({{8{sp3_vy[2]}}, sp3_vy});

    wire [1:0] host_bg_mode;
    wire [9:0] host_sp0_x;
    wire [9:0] host_sp0_y;
    wire [5:0] host_sp0_color;
    wire [1:0] host_sp0_glyph;
    wire host_sp0_en;
    wire [9:0] host_sp1_x;
    wire [9:0] host_sp1_y;
    wire [5:0] host_sp1_color;
    wire [1:0] host_sp1_glyph;
    wire host_sp1_en;
    wire [9:0] host_sp2_x;
    wire [9:0] host_sp2_y;
    wire [5:0] host_sp2_color;
    wire [1:0] host_sp2_glyph;
    wire host_sp2_en;
    wire [9:0] host_sp3_x;
    wire [9:0] host_sp3_y;
    wire [5:0] host_sp3_color;
    wire [1:0] host_sp3_glyph;
    wire host_sp3_en;

    wire [1:0] render_bg_mode = host_mode ? host_bg_mode : ui_in[1:0];
    wire [9:0] render_sp0_x = host_mode ? host_sp0_x : sp0_x;
    wire [9:0] render_sp0_y = host_mode ? host_sp0_y : sp0_y;
    wire [5:0] render_sp0_color = host_mode ? host_sp0_color : sp0_color;
    wire [1:0] render_sp0_glyph = host_mode ? host_sp0_glyph : sp0_glyph;
    wire render_sp0_en = host_mode ? host_sp0_en : sp0_en;
    wire [9:0] render_sp1_x = host_mode ? host_sp1_x : sp1_x;
    wire [9:0] render_sp1_y = host_mode ? host_sp1_y : sp1_y;
    wire [5:0] render_sp1_color = host_mode ? host_sp1_color : sp1_color;
    wire [1:0] render_sp1_glyph = host_mode ? host_sp1_glyph : sp1_glyph;
    wire render_sp1_en = host_mode ? host_sp1_en : sp1_en;
    wire [9:0] render_sp2_x = host_mode ? host_sp2_x : sp2_x;
    wire [9:0] render_sp2_y = host_mode ? host_sp2_y : sp2_y;
    wire [5:0] render_sp2_color = host_mode ? host_sp2_color : sp2_color;
    wire [1:0] render_sp2_glyph = host_mode ? host_sp2_glyph : sp2_glyph;
    wire render_sp2_en = host_mode ? host_sp2_en : sp2_en;
    wire [9:0] render_sp3_x = host_mode ? host_sp3_x : sp3_x;
    wire [9:0] render_sp3_y = host_mode ? host_sp3_y : sp3_y;
    wire [5:0] render_sp3_color = host_mode ? host_sp3_color : sp3_color;
    wire [1:0] render_sp3_glyph = host_mode ? host_sp3_glyph : sp3_glyph;
    wire render_sp3_en = host_mode ? host_sp3_en : sp3_en;

    wire [1:0] r_next;
    wire [1:0] g_next;
    wire [1:0] b_next;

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

    spi_cmd_rx command_receiver (
        .clk(clk),
        .rst_n(rst_n),
        .spi_cs_n(uio_in[0]),
        .spi_mosi(uio_in[1]),
        .spi_sck(uio_in[3]),
        .cmd_valid(cmd_valid),
        .cmd_addr(cmd_addr),
        .cmd_data(cmd_data)
    );

    gpu_regs registers (
        .clk(clk),
        .rst_n(rst_n),
        .vblank_start(vblank_start),
        .cmd_valid(cmd_valid),
        .cmd_addr(cmd_addr),
        .cmd_data(cmd_data),
        .bg_mode(host_bg_mode),
        .sp0_x(host_sp0_x),
        .sp0_y(host_sp0_y),
        .sp0_color(host_sp0_color),
        .sp0_glyph(host_sp0_glyph),
        .sp0_en(host_sp0_en),
        .sp1_x(host_sp1_x),
        .sp1_y(host_sp1_y),
        .sp1_color(host_sp1_color),
        .sp1_glyph(host_sp1_glyph),
        .sp1_en(host_sp1_en),
        .sp2_x(host_sp2_x),
        .sp2_y(host_sp2_y),
        .sp2_color(host_sp2_color),
        .sp2_glyph(host_sp2_glyph),
        .sp2_en(host_sp2_en),
        .sp3_x(host_sp3_x),
        .sp3_y(host_sp3_y),
        .sp3_color(host_sp3_color),
        .sp3_glyph(host_sp3_glyph),
        .sp3_en(host_sp3_en)
    );

    pixel_pipe renderer (
        .x(x),
        .y(y),
        .video_active(video_active),
        .frame_cnt(frame_cnt),
        .bg_mode(render_bg_mode),
        .sp0_x(render_sp0_x),
        .sp0_y(render_sp0_y),
        .sp0_color(render_sp0_color),
        .sp0_glyph(render_sp0_glyph),
        .sp0_en(render_sp0_en),
        .sp1_x(render_sp1_x),
        .sp1_y(render_sp1_y),
        .sp1_color(render_sp1_color),
        .sp1_glyph(render_sp1_glyph),
        .sp1_en(render_sp1_en),
        .sp2_x(render_sp2_x),
        .sp2_y(render_sp2_y),
        .sp2_color(render_sp2_color),
        .sp2_glyph(render_sp2_glyph),
        .sp2_en(render_sp2_en),
        .sp3_x(render_sp3_x),
        .sp3_y(render_sp3_y),
        .sp3_color(render_sp3_color),
        .sp3_glyph(render_sp3_glyph),
        .sp3_en(render_sp3_en),
        .r_out(r_next),
        .g_out(g_next),
        .b_out(b_next)
    );

    always @(posedge clk) begin
        if (!rst_n) begin
            frame_cnt <= 10'd0;

            sp0_x <= 10'd40;
            sp0_y <= 10'd4;
            sp0_vx <= 3'sd2;
            sp0_vy <= 3'sd1;
            sp0_color <= 6'b00_11_11;
            sp0_glyph <= 2'd0;
            sp0_en <= 1'b1;

            sp1_x <= 10'd200;
            sp1_y <= 10'd120;
            sp1_vx <= -3'sd1;
            sp1_vy <= 3'sd2;
            sp1_color <= 6'b00_11_00;
            sp1_glyph <= 2'd1;
            sp1_en <= 1'b1;

            sp2_x <= 10'd420;
            sp2_y <= 10'd240;
            sp2_vx <= 3'sd1;
            sp2_vy <= -3'sd2;
            sp2_color <= 6'b11_11_00;
            sp2_glyph <= 2'd2;
            sp2_en <= 1'b1;

            sp3_x <= 10'd520;
            sp3_y <= 10'd360;
            sp3_vx <= -3'sd2;
            sp3_vy <= -3'sd1;
            sp3_color <= 6'b11_00_00;
            sp3_glyph <= 2'd3;
            sp3_en <= 1'b1;
        end else if (vblank_start) begin
            frame_cnt <= frame_cnt + 10'd1;

            if (!ui_in[2]) begin
                if (sp0_x_next < 11'sd4) begin
                    sp0_x <= 10'd4;
                    sp0_vx <= -sp0_vx;
                end else if (sp0_x_next > 11'sd604) begin
                    sp0_x <= 10'd604;
                    sp0_vx <= -sp0_vx;
                end else begin
                    sp0_x <= sp0_x_next[9:0];
                end
                if (sp0_y_next < 11'sd4) begin
                    sp0_y <= 10'd4;
                    sp0_vy <= -sp0_vy;
                end else if (sp0_y_next > 11'sd444) begin
                    sp0_y <= 10'd444;
                    sp0_vy <= -sp0_vy;
                end else begin
                    sp0_y <= sp0_y_next[9:0];
                end

                if (sp1_x_next < 11'sd4) begin
                    sp1_x <= 10'd4;
                    sp1_vx <= -sp1_vx;
                end else if (sp1_x_next > 11'sd604) begin
                    sp1_x <= 10'd604;
                    sp1_vx <= -sp1_vx;
                end else begin
                    sp1_x <= sp1_x_next[9:0];
                end
                if (sp1_y_next < 11'sd4) begin
                    sp1_y <= 10'd4;
                    sp1_vy <= -sp1_vy;
                end else if (sp1_y_next > 11'sd444) begin
                    sp1_y <= 10'd444;
                    sp1_vy <= -sp1_vy;
                end else begin
                    sp1_y <= sp1_y_next[9:0];
                end

                if (sp2_x_next < 11'sd4) begin
                    sp2_x <= 10'd4;
                    sp2_vx <= -sp2_vx;
                end else if (sp2_x_next > 11'sd604) begin
                    sp2_x <= 10'd604;
                    sp2_vx <= -sp2_vx;
                end else begin
                    sp2_x <= sp2_x_next[9:0];
                end
                if (sp2_y_next < 11'sd4) begin
                    sp2_y <= 10'd4;
                    sp2_vy <= -sp2_vy;
                end else if (sp2_y_next > 11'sd444) begin
                    sp2_y <= 10'd444;
                    sp2_vy <= -sp2_vy;
                end else begin
                    sp2_y <= sp2_y_next[9:0];
                end

                if (sp3_x_next < 11'sd4) begin
                    sp3_x <= 10'd4;
                    sp3_vx <= -sp3_vx;
                end else if (sp3_x_next > 11'sd604) begin
                    sp3_x <= 10'd604;
                    sp3_vx <= -sp3_vx;
                end else begin
                    sp3_x <= sp3_x_next[9:0];
                end
                if (sp3_y_next < 11'sd4) begin
                    sp3_y <= 10'd4;
                    sp3_vy <= -sp3_vy;
                end else if (sp3_y_next > 11'sd444) begin
                    sp3_y <= 10'd444;
                    sp3_vy <= -sp3_vy;
                end else begin
                    sp3_y <= sp3_y_next[9:0];
                end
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

    assign uio_out = {2'b00, vblank_active, vblank_start, 4'b0000};
    assign uio_oe = 8'b0011_0000;

    wire _unused = &{ena, ui_in[7:4], uio_in[7:4], uio_in[2]};

endmodule

`default_nettype wire
