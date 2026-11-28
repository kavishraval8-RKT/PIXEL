`default_nettype none

module pixel_pipe (
    input  wire [9:0] x,
    input  wire [9:0] y,
    input  wire       video_active,
    input  wire [9:0] frame_cnt,
    input  wire [1:0] bg_mode,
    input  wire [9:0] sp0_x,
    input  wire [9:0] sp0_y,
    input  wire [5:0] sp0_color,
    input  wire [1:0] sp0_glyph,
    input  wire       sp0_en,
    input  wire [9:0] sp1_x,
    input  wire [9:0] sp1_y,
    input  wire [5:0] sp1_color,
    input  wire [1:0] sp1_glyph,
    input  wire       sp1_en,
    input  wire [9:0] sp2_x,
    input  wire [9:0] sp2_y,
    input  wire [5:0] sp2_color,
    input  wire [1:0] sp2_glyph,
    input  wire       sp2_en,
    input  wire [9:0] sp3_x,
    input  wire [9:0] sp3_y,
    input  wire [5:0] sp3_color,
    input  wire [1:0] sp3_glyph,
    input  wire       sp3_en,
    output reg  [1:0] r_out,
    output reg  [1:0] g_out,
    output reg  [1:0] b_out
);

    wire [9:0] sp0_dx = x - sp0_x;
    wire [9:0] sp0_dy = y - sp0_y;
    wire [9:0] sp1_dx = x - sp1_x;
    wire [9:0] sp1_dy = y - sp1_y;
    wire [9:0] sp2_dx = x - sp2_x;
    wire [9:0] sp2_dy = y - sp2_y;
    wire [9:0] sp3_dx = x - sp3_x;
    wire [9:0] sp3_dy = y - sp3_y;

    wire sp0_in_box = sp0_en && (x >= sp0_x) && (x < sp0_x + 10'd32) &&
                      (y >= sp0_y) && (y < sp0_y + 10'd32);
    wire sp1_in_box = sp1_en && (x >= sp1_x) && (x < sp1_x + 10'd32) &&
                      (y >= sp1_y) && (y < sp1_y + 10'd32);
    wire sp2_in_box = sp2_en && (x >= sp2_x) && (x < sp2_x + 10'd32) &&
                      (y >= sp2_y) && (y < sp2_y + 10'd32);
    wire sp3_in_box = sp3_en && (x >= sp3_x) && (x < sp3_x + 10'd32) &&
                      (y >= sp3_y) && (y < sp3_y + 10'd32);

    wire [7:0] sp0_row_bits;
    wire [7:0] sp1_row_bits;
    wire [7:0] sp2_row_bits;
    wire [7:0] sp3_row_bits;

    sprite_rom sp0_rom (.glyph_id(sp0_glyph), .row(sp0_dy[4:2]), .row_bits(sp0_row_bits));
    sprite_rom sp1_rom (.glyph_id(sp1_glyph), .row(sp1_dy[4:2]), .row_bits(sp1_row_bits));
    sprite_rom sp2_rom (.glyph_id(sp2_glyph), .row(sp2_dy[4:2]), .row_bits(sp2_row_bits));
    sprite_rom sp3_rom (.glyph_id(sp3_glyph), .row(sp3_dy[4:2]), .row_bits(sp3_row_bits));

    wire sp0_hit = sp0_in_box && sp0_row_bits[3'd7 - sp0_dx[4:2]];
    wire sp1_hit = sp1_in_box && sp1_row_bits[3'd7 - sp1_dx[4:2]];
    wire sp2_hit = sp2_in_box && sp2_row_bits[3'd7 - sp2_dx[4:2]];
    wire sp3_hit = sp3_in_box && sp3_row_bits[3'd7 - sp3_dx[4:2]];

    wire [7:0] anim_x = x[7:0] + {frame_cnt[5:0], 2'b00};
    wire frame_border = (x < 10'd4) || (x >= 10'd636) ||
                        (y < 10'd4) || (y >= 10'd476);

    reg [5:0] bg_color;
    always @* begin
        case (bg_mode)
            2'b00: begin
                if ((x[4:0] == 5'd0) || (y[4:0] == 5'd0))
                    bg_color = 6'b00_00_01;
                else
                    bg_color = 6'b00_00_00;
            end
            2'b01: bg_color = {anim_x[7:6], y[7:6],
                               (anim_x[6:5] ^ y[6:5])};
            2'b10: bg_color = {x[7:6], y[7:6], y[8], x[8]};
            default: bg_color = 6'b00_00_00;
        endcase
    end

    always @* begin
        r_out = 2'b00;
        g_out = 2'b00;
        b_out = 2'b00;

        if (video_active) begin
            if (frame_border) begin
                r_out = 2'b11;
                g_out = 2'b11;
                b_out = 2'b11;
            end else if ((bg_mode != 2'b10) && sp0_hit) begin
                {r_out, g_out, b_out} = sp0_color;
            end else if ((bg_mode != 2'b10) && sp1_hit) begin
                {r_out, g_out, b_out} = sp1_color;
            end else if ((bg_mode != 2'b10) && sp2_hit) begin
                {r_out, g_out, b_out} = sp2_color;
            end else if ((bg_mode != 2'b10) && sp3_hit) begin
                {r_out, g_out, b_out} = sp3_color;
            end else begin
                {r_out, g_out, b_out} = bg_color;
            end
        end
    end

    wire _unused = &{frame_cnt[9:6],
                     sp0_dx[9:5], sp0_dx[1:0], sp0_dy[9:5], sp0_dy[1:0],
                     sp1_dx[9:5], sp1_dx[1:0], sp1_dy[9:5], sp1_dy[1:0],
                     sp2_dx[9:5], sp2_dx[1:0], sp2_dy[9:5], sp2_dy[1:0],
                     sp3_dx[9:5], sp3_dx[1:0], sp3_dy[9:5], sp3_dy[1:0],
                     anim_x[4:0]};

endmodule

`default_nettype wire
