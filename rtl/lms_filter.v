// Sequential LMS adaptive filter: one multiply per clock.
// x, d, e are Q1.15. Weights are Q1.23. Step size = 2^-MU_SHIFT.
module lms_filter #(
    parameter TAPS = 16,
    parameter MU_SHIFT = 4
)(
    input                    clk,
    input                    rst,      // synchronous, active high
    input                    start,    // pulse when x_in and d_in are valid
    input      signed [15:0] x_in,     // reference noise
    input      signed [15:0] d_in,     // signal + noise
    output reg signed [15:0] e_out,    // cleaned signal (error)
    output reg               done      // one-clock pulse
);
    localparam IDLE = 2'd0, MAC = 2'd1, ERR = 2'd2, UPDATE = 2'd3;

    reg [1:0] state;
    reg signed [15:0] x [0:TAPS-1];    // delay line
    reg signed [23:0] w [0:TAPS-1];    // weights
    reg signed [15:0] d_reg;
    reg signed [47:0] acc;
    integer k, i;

    // saturation helpers
    function signed [15:0] sat16(input signed [47:0] v);
        if      (v >  48'sd32767) sat16 = 16'sh7fff;
        else if (v < -48'sd32768) sat16 = 16'sh8000;
        else                      sat16 = v[15:0];
    endfunction

    function signed [23:0] sat24(input signed [47:0] v);
        if      (v >  48'sd8388607) sat24 = 24'sh7fffff;
        else if (v < -48'sd8388608) sat24 = 24'sh800000;
        else                        sat24 = v[23:0];
    endfunction

    wire signed [39:0] mac_prod = w[k] * x[k];
    wire signed [31:0] upd_prod = e_out * x[k];
    wire signed [15:0] y        = sat16(acc >>> 23);
    wire signed [47:0] delta    = upd_prod >>> (7 + MU_SHIFT);

    always @(posedge clk) begin
        if (rst) begin
            state <= IDLE; done <= 1'b0; e_out <= 16'sd0;
            acc <= 48'sd0; k <= 0; d_reg <= 16'sd0;
            for (i = 0; i < TAPS; i = i + 1) begin
                x[i] <= 16'sd0; w[i] <= 24'sd0;
            end
        end else begin
            done <= 1'b0;
            case (state)
                IDLE: if (start) begin
                    for (i = TAPS-1; i > 0; i = i - 1) x[i] <= x[i-1];
                    x[0] <= x_in; d_reg <= d_in;
                    acc <= 48'sd0; k <= 0; state <= MAC;
                end
                MAC: begin
                    acc <= acc + mac_prod;
                    if (k == TAPS-1) state <= ERR;
                    else k <= k + 1;
                end
                ERR: begin
                    e_out <= sat16(d_reg - y);
                    k <= 0; state <= UPDATE;
                end
                UPDATE: begin
                    w[k] <= sat24(w[k] + delta);
                    if (k == TAPS-1) begin done <= 1'b1; state <= IDLE; end
                    else k <= k + 1;
                end
            endcase
        end
    end
endmodule
