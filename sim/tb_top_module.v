`timescale 1ns / 1ps

module tb_top_module;

    reg clk;
    reg reset_n;
    reg [7:0] switches;
    wire [15:0] leds;
    wire led16_r;
    wire led16_g;
    wire fan_pwm;
    tri1 tmp_scl;
    tri1 tmp_sda;
    wire [7:0] anodes;
    wire ca, cb, cc, cd, ce, cf, cg, dp;

    top_module #(
        .CLK_FREQ_HZ(1000000),
        .I2C_FREQ_HZ(100000),
        .POLL_INTERVAL_MS(1),
        .PWM_FREQ_HZ(100000),
        .DISPLAY_DIGIT_REFRESH_HZ(100)
    ) dut (
        .CLK100MHZ(clk),
        .CPU_RESETN(reset_n),
        .SW(switches),
        .LED(leds),
        .LED16_R(led16_r),
        .LED16_G(led16_g),
        .FAN_PWM(fan_pwm),
        .TMP_SCL(tmp_scl),
        .TMP_SDA(tmp_sda),
        .AN(anodes),
        .CA(ca), .CB(cb), .CC(cc), .CD(cd),
        .CE(ce), .CF(cf), .CG(cg), .DP(dp)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    task check_manual_bar;
        input integer temperature;
        input [15:0] expected_leds;
        begin
            switches = (temperature << 1) | 1'b1;
            repeat (2) @(negedge clk);
            if (leds !== expected_leds) begin
                $display("FAIL: MANUAL %0d C produced LED bar %h; expected %h",
                         temperature, leds, expected_leds);
                $finish;
            end
        end
    endtask

    initial begin
        reset_n = 1'b0;
        switches = 8'd0;
        repeat (3) @(negedge clk);
        reset_n = 1'b1;

        check_manual_bar(25, 16'h0000);
        check_manual_bar(30, 16'h000F);
        check_manual_bar(35, 16'h00FF);
        check_manual_bar(40, 16'h0FFF);
        check_manual_bar(45, 16'hFFFF);

        // Return to AUTO with no sensor model attached: manual control above
        // has already demonstrated operation independent of I2C responses.
        switches = 8'd0;
        repeat (2) @(negedge clk);
        if (leds !== 16'h0000) begin
            $display("FAIL: AUTO without valid sensor data should indicate 0%%");
            $finish;
        end

        $display("PASS: top_module manual selection and fan LED bar");
        $finish;
    end

endmodule
