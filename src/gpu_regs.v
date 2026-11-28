`default_nettype none

module gpu_regs (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       vblank_start,
    input  wire       cmd_valid,
    input  wire [7:0] cmd_addr,
    input  wire [7:0] cmd_data,
    output reg  [1:0] bg_mode,
    output reg  [9:0] sp0_x,
    output reg  [9:0] sp0_y,
    output reg  [5:0] sp0_color,
    output reg  [1:0] sp0_glyph,
    output reg        sp0_en,
    output reg  [9:0] sp1_x,
    output reg  [9:0] sp1_y,
    output reg  [5:0] sp1_color,
    output reg  [1:0] sp1_glyph,
    output reg        sp1_en,
    output reg  [9:0] sp2_x,
    output reg  [9:0] sp2_y,
    output reg  [5:0] sp2_color,
    output reg  [1:0] sp2_glyph,
    output reg        sp2_en,
    output reg  [9:0] sp3_x,
    output reg  [9:0] sp3_y,
    output reg  [5:0] sp3_color,
    output reg  [1:0] sp3_glyph,
    output reg        sp3_en
);

    reg [1:0] sh_bg_mode;
    reg [9:0] sh_sp0_x;
    reg [9:0] sh_sp0_y;
    reg [5:0] sh_sp0_color;
    reg [1:0] sh_sp0_glyph;
    reg sh_sp0_en;
    reg [9:0] sh_sp1_x;
    reg [9:0] sh_sp1_y;
    reg [5:0] sh_sp1_color;
    reg [1:0] sh_sp1_glyph;
    reg sh_sp1_en;
    reg [9:0] sh_sp2_x;
    reg [9:0] sh_sp2_y;
    reg [5:0] sh_sp2_color;
    reg [1:0] sh_sp2_glyph;
    reg sh_sp2_en;
    reg [9:0] sh_sp3_x;
    reg [9:0] sh_sp3_y;
    reg [5:0] sh_sp3_color;
    reg [1:0] sh_sp3_glyph;
    reg sh_sp3_en;
    reg commit_pending;

    wire immediate_commit = cmd_valid && (cmd_addr == 8'h1F) && cmd_data[0];
    wire blank_commit = vblank_start && commit_pending;

    always @(posedge clk) begin
        if (!rst_n) begin
            sh_bg_mode <= 2'b00;
            sh_sp0_x <= 10'd40;
            sh_sp0_y <= 10'd4;
            sh_sp0_color <= 6'b00_11_11;
            sh_sp0_glyph <= 2'd0;
            sh_sp0_en <= 1'b1;
            sh_sp1_x <= 10'd200;
            sh_sp1_y <= 10'd120;
            sh_sp1_color <= 6'b00_11_00;
            sh_sp1_glyph <= 2'd1;
            sh_sp1_en <= 1'b1;
            sh_sp2_x <= 10'd420;
            sh_sp2_y <= 10'd240;
            sh_sp2_color <= 6'b11_11_00;
            sh_sp2_glyph <= 2'd2;
            sh_sp2_en <= 1'b1;
            sh_sp3_x <= 10'd520;
            sh_sp3_y <= 10'd360;
            sh_sp3_color <= 6'b11_00_00;
            sh_sp3_glyph <= 2'd3;
            sh_sp3_en <= 1'b1;

            bg_mode <= 2'b00;
            sp0_x <= 10'd40;
            sp0_y <= 10'd4;
            sp0_color <= 6'b00_11_11;
            sp0_glyph <= 2'd0;
            sp0_en <= 1'b1;
            sp1_x <= 10'd200;
            sp1_y <= 10'd120;
            sp1_color <= 6'b00_11_00;
            sp1_glyph <= 2'd1;
            sp1_en <= 1'b1;
            sp2_x <= 10'd420;
            sp2_y <= 10'd240;
            sp2_color <= 6'b11_11_00;
            sp2_glyph <= 2'd2;
            sp2_en <= 1'b1;
            sp3_x <= 10'd520;
            sp3_y <= 10'd360;
            sp3_color <= 6'b11_00_00;
            sp3_glyph <= 2'd3;
            sp3_en <= 1'b1;
            commit_pending <= 1'b0;
        end else begin
            if (cmd_valid) begin
                case (cmd_addr)
                    8'h00: sh_sp0_x[7:0] <= cmd_data;
                    8'h01: sh_sp0_y[7:0] <= cmd_data;
                    8'h02: begin
                        sh_sp0_en <= cmd_data[7];
                        sh_sp0_glyph <= cmd_data[5:4];
                        sh_sp0_y[9:8] <= cmd_data[3:2];
                        sh_sp0_x[9:8] <= cmd_data[1:0];
                    end
                    8'h03: sh_sp0_color <= cmd_data[5:0];
                    8'h04: sh_sp1_x[7:0] <= cmd_data;
                    8'h05: sh_sp1_y[7:0] <= cmd_data;
                    8'h06: begin
                        sh_sp1_en <= cmd_data[7];
                        sh_sp1_glyph <= cmd_data[5:4];
                        sh_sp1_y[9:8] <= cmd_data[3:2];
                        sh_sp1_x[9:8] <= cmd_data[1:0];
                    end
                    8'h07: sh_sp1_color <= cmd_data[5:0];
                    8'h08: sh_sp2_x[7:0] <= cmd_data;
                    8'h09: sh_sp2_y[7:0] <= cmd_data;
                    8'h0A: begin
                        sh_sp2_en <= cmd_data[7];
                        sh_sp2_glyph <= cmd_data[5:4];
                        sh_sp2_y[9:8] <= cmd_data[3:2];
                        sh_sp2_x[9:8] <= cmd_data[1:0];
                    end
                    8'h0B: sh_sp2_color <= cmd_data[5:0];
                    8'h0C: sh_sp3_x[7:0] <= cmd_data;
                    8'h0D: sh_sp3_y[7:0] <= cmd_data;
                    8'h0E: begin
                        sh_sp3_en <= cmd_data[7];
                        sh_sp3_glyph <= cmd_data[5:4];
                        sh_sp3_y[9:8] <= cmd_data[3:2];
                        sh_sp3_x[9:8] <= cmd_data[1:0];
                    end
                    8'h0F: sh_sp3_color <= cmd_data[5:0];
                    8'h10: sh_bg_mode <= cmd_data[1:0];
                    default: begin
                    end
                endcase
            end

            if (cmd_valid && (cmd_addr == 8'h1F))
                commit_pending <= !cmd_data[0];
            else if (blank_commit)
                commit_pending <= 1'b0;

            if (immediate_commit || blank_commit) begin
                bg_mode <= sh_bg_mode;
                sp0_x <= sh_sp0_x;
                sp0_y <= sh_sp0_y;
                sp0_color <= sh_sp0_color;
                sp0_glyph <= sh_sp0_glyph;
                sp0_en <= sh_sp0_en;
                sp1_x <= sh_sp1_x;
                sp1_y <= sh_sp1_y;
                sp1_color <= sh_sp1_color;
                sp1_glyph <= sh_sp1_glyph;
                sp1_en <= sh_sp1_en;
                sp2_x <= sh_sp2_x;
                sp2_y <= sh_sp2_y;
                sp2_color <= sh_sp2_color;
                sp2_glyph <= sh_sp2_glyph;
                sp2_en <= sh_sp2_en;
                sp3_x <= sh_sp3_x;
                sp3_y <= sh_sp3_y;
                sp3_color <= sh_sp3_color;
                sp3_glyph <= sh_sp3_glyph;
                sp3_en <= sh_sp3_en;
            end
        end
    end

    wire _unused = &{cmd_data[6]};

endmodule

`default_nettype wire
