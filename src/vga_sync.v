`default_nettype none

module vga_sync (
    input  wire       clk,
    input  wire       rst_n,
    output wire [9:0] x,
    output wire [9:0] y,
    output wire       video_active,
    output wire       hsync_n,
    output wire       vsync_n,
    output wire       vblank_start
);

    localparam [9:0] H_ACTIVE = 10'd640;
    localparam [9:0] H_FP     = 10'd16;
    localparam [9:0] H_SYNC   = 10'd96;
    localparam [9:0] H_TOTAL  = 10'd800;
    localparam [9:0] V_ACTIVE = 10'd480;
    localparam [9:0] V_FP     = 10'd10;
    localparam [9:0] V_SYNC   = 10'd2;
    localparam [9:0] V_TOTAL  = 10'd525;

    reg [9:0] h_cnt;
    reg [9:0] v_cnt;

    always @(posedge clk) begin
        if (!rst_n) begin
            h_cnt <= 10'd0;
            v_cnt <= 10'd0;
        end else if (h_cnt == H_TOTAL - 10'd1) begin
            h_cnt <= 10'd0;
            if (v_cnt == V_TOTAL - 10'd1)
                v_cnt <= 10'd0;
            else
                v_cnt <= v_cnt + 10'd1;
        end else begin
            h_cnt <= h_cnt + 10'd1;
        end
    end

    assign x = h_cnt;
    assign y = v_cnt;
    assign video_active = (h_cnt < H_ACTIVE) && (v_cnt < V_ACTIVE);
    assign hsync_n = !((h_cnt >= H_ACTIVE + H_FP) &&
                       (h_cnt < H_ACTIVE + H_FP + H_SYNC));
    assign vsync_n = !((v_cnt >= V_ACTIVE + V_FP) &&
                       (v_cnt < V_ACTIVE + V_FP + V_SYNC));
    assign vblank_start = (h_cnt == 10'd0) && (v_cnt == V_ACTIVE);

endmodule

`default_nettype wire
