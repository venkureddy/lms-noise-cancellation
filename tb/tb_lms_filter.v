`timescale 1ns/1ps
// Self-checking testbench: compares RTL output with the reference vectors
module tb_lms_filter;
    localparam N = 4000;
    reg clk = 0, rst = 1, start = 0;
    reg signed [15:0] x_in = 0, d_in = 0;
    wire signed [15:0] e_out;
    wire done;
    reg [15:0] xm [0:N-1], dm [0:N-1], em [0:N-1];
    integer n, errors = 0;

    lms_filter dut (.clk(clk), .rst(rst), .start(start), .x_in(x_in),
                    .d_in(d_in), .e_out(e_out), .done(done));
    always #5 clk = ~clk;

    initial begin        // watchdog: 4000 samples need about 1.4 ms
        #2_000_000;
        $display("FAIL: timeout, done never arrived");
        $finish;
    end

    initial begin
        $readmemh("vectors/x.hex", xm);
        $readmemh("vectors/d.hex", dm);
        $readmemh("vectors/e.hex", em);
        // stop if any vector is missing or unknown (prevents a false PASS)
        for (n = 0; n < N; n = n + 1)
            if (^{xm[n], dm[n], em[n]} === 1'bx) begin
                $display("FAIL: vector %0d is missing or invalid", n);
                $finish;
            end
        $dumpfile("results/lms.vcd");
        $dumpvars(0, tb_lms_filter);
        repeat (3) @(negedge clk);
        rst = 0;
        for (n = 0; n < N; n = n + 1) begin
            @(negedge clk); x_in = xm[n]; d_in = dm[n]; start = 1;
            @(negedge clk); start = 0;
            wait (done); @(negedge clk);
            if (e_out !== $signed(em[n])) begin
                errors = errors + 1;
                if (errors <= 5) $display("Mismatch at sample %0d", n);
            end
        end
        if (errors == 0) $display("PASS: all %0d samples match", N);
        else             $display("FAIL: %0d mismatches", errors);
        $finish;
    end
endmodule
