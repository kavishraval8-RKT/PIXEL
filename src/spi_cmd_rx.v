`default_nettype none

module spi_cmd_rx (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       spi_cs_n,
    input  wire       spi_mosi,
    input  wire       spi_sck,
    output reg        cmd_valid,
    output reg  [7:0] cmd_addr,
    output reg  [7:0] cmd_data
);

    reg cs_n_s0;
    reg cs_n_s1;
    reg mosi_s0;
    reg mosi_s1;
    reg sck_s0;
    reg sck_s1;
    reg sck_s2;

    reg [3:0] bit_cnt;
    reg [14:0] shift_reg;

    wire sck_rise = sck_s1 && !sck_s2;

    always @(posedge clk) begin
        if (!rst_n) begin
            cs_n_s0 <= 1'b1;
            cs_n_s1 <= 1'b1;
            mosi_s0 <= 1'b0;
            mosi_s1 <= 1'b0;
            sck_s0 <= 1'b0;
            sck_s1 <= 1'b0;
            sck_s2 <= 1'b0;
        end else begin
            cs_n_s0 <= spi_cs_n;
            cs_n_s1 <= cs_n_s0;
            mosi_s0 <= spi_mosi;
            mosi_s1 <= mosi_s0;
            sck_s0 <= spi_sck;
            sck_s1 <= sck_s0;
            sck_s2 <= sck_s1;
        end
    end

    always @(posedge clk) begin
        if (!rst_n) begin
            bit_cnt <= 4'd0;
            shift_reg <= 15'd0;
            cmd_valid <= 1'b0;
            cmd_addr <= 8'd0;
            cmd_data <= 8'd0;
        end else begin
            cmd_valid <= 1'b0;
            if (cs_n_s1) begin
                bit_cnt <= 4'd0;
                shift_reg <= 15'd0;
            end else if (sck_rise) begin
                shift_reg <= {shift_reg[13:0], mosi_s1};
                if (bit_cnt == 4'd15) begin
                    {cmd_addr, cmd_data} <= {shift_reg, mosi_s1};
                    cmd_valid <= 1'b1;
                    bit_cnt <= 4'd0;
                end else begin
                    bit_cnt <= bit_cnt + 4'd1;
                end
            end
        end
    end

endmodule

`default_nettype wire
