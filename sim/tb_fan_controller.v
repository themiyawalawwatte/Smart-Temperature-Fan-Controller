`timescale 1ns / 1ps

module tb_fan_controller;

    reg signed [10:0] temperature_c;
    wire [6:0] fan_percent;

    fan_controller dut (
        .temperature_c(temperature_c),
        .fan_percent(fan_percent)
    );

    task check_speed;
        input signed [10:0] test_temperature;
        input [6:0] expected_percent;
        begin
            temperature_c = test_temperature;
            #1;
            if (fan_percent !== expected_percent) begin
                $display("FAIL: %0d C produced %0d%%; expected %0d%%",
                         test_temperature, fan_percent, expected_percent);
                $finish;
            end
        end
    endtask

    initial begin
        check_speed(-10, 0);
        check_speed(25, 0);
        check_speed(29, 0);
        check_speed(30, 25);
        check_speed(34, 25);
        check_speed(35, 50);
        check_speed(39, 50);
        check_speed(40, 75);
        check_speed(44, 75);
        check_speed(45, 100);
        check_speed(80, 100);
        $display("PASS: fan_controller threshold cases");
        $finish;
    end

endmodule
