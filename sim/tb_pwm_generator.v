`timescale 1ns / 1ps

module tb_pwm_generator;

    reg clk;
    reg reset;
    reg [6:0] fan_percent;
    wire pwm_out;
    integer high_cycles;
    integer i;

    // A ten-clock period makes complete PWM cycles quick to inspect.
    pwm_generator #(
        .CLK_FREQ_HZ(10000),
        .PWM_FREQ_HZ(1000)
    ) dut (
        .clk(clk),
        .reset(reset),
        .fan_percent(fan_percent),
        .pwm_out(pwm_out)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    task check_duty;
        input [6:0] percent;
        input integer expected_high_cycles;
        begin
            fan_percent = percent;
            // Start sampling at a cycle boundary after synchronous reset.
            @(negedge clk);
            reset = 1'b1;
            @(negedge clk);
            reset = 1'b0;
            high_cycles = 0;
            for (i = 0; i < 10; i = i + 1) begin
                @(posedge clk);
                #1;
                if (pwm_out)
                    high_cycles = high_cycles + 1;
            end
            if (high_cycles != expected_high_cycles) begin
                $display("FAIL: %0d%% had %0d high clocks; expected %0d",
                         percent, high_cycles, expected_high_cycles);
                $finish;
            end
        end
    endtask

    initial begin
        reset = 1'b1;
        fan_percent = 0;
        repeat (2) @(negedge clk);
        if (pwm_out !== 1'b0) begin
            $display("FAIL: PWM output was not low during reset");
            $finish;
        end

        check_duty(0, 0);
        check_duty(25, 2);
        check_duty(50, 5);
        check_duty(75, 7);
        check_duty(100, 10);
        $display("PASS: pwm_generator reset and duty-cycle cases");
        $finish;
    end

endmodule
