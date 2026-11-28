`default_nettype none

module sprite_rom (
    input  wire [1:0] glyph_id,
    input  wire [2:0] row,
    output reg  [7:0] row_bits
);

    always @* begin
        case (glyph_id)
            2'd0: begin
                case (row)
                    3'd0: row_bits = 8'b00011000;
                    3'd1: row_bits = 8'b00111100;
                    3'd2: row_bits = 8'b00100100;
                    3'd3: row_bits = 8'b00111100;
                    3'd4: row_bits = 8'b01111110;
                    3'd5: row_bits = 8'b11111111;
                    3'd6: row_bits = 8'b10111101;
                    3'd7: row_bits = 8'b00100100;
                    default: row_bits = 8'b00000000;
                endcase
            end
            2'd1: begin
                case (row)
                    3'd0: row_bits = 8'b00011000;
                    3'd1: row_bits = 8'b00111100;
                    3'd2: row_bits = 8'b01111110;
                    3'd3: row_bits = 8'b11011011;
                    3'd4: row_bits = 8'b11111111;
                    3'd5: row_bits = 8'b10100101;
                    3'd6: row_bits = 8'b00100100;
                    3'd7: row_bits = 8'b01000010;
                    default: row_bits = 8'b00000000;
                endcase
            end
            2'd2: begin
                case (row)
                    3'd0: row_bits = 8'b00011000;
                    3'd1: row_bits = 8'b00111100;
                    3'd2: row_bits = 8'b01111110;
                    3'd3: row_bits = 8'b11111111;
                    3'd4: row_bits = 8'b11111111;
                    3'd5: row_bits = 8'b01111110;
                    3'd6: row_bits = 8'b00111100;
                    3'd7: row_bits = 8'b00011000;
                    default: row_bits = 8'b00000000;
                endcase
            end
            2'd3: begin
                case (row)
                    3'd0: row_bits = 8'b01100110;
                    3'd1: row_bits = 8'b11111111;
                    3'd2: row_bits = 8'b11111111;
                    3'd3: row_bits = 8'b11111111;
                    3'd4: row_bits = 8'b01111110;
                    3'd5: row_bits = 8'b00111100;
                    3'd6: row_bits = 8'b00011000;
                    3'd7: row_bits = 8'b00000000;
                    default: row_bits = 8'b00000000;
                endcase
            end
            default: row_bits = 8'b00000000;
        endcase
    end

endmodule

`default_nettype wire
