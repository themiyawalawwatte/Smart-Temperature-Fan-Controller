`timescale 1ns / 1ps

module tb_temperature_converter;

    reg [15:0] sensor_raw;
    wire signed [10:0] temperature_c;
    wire [3:0] temperature_fraction;
    wire temperature_negative;

    temperature_converter dut (
        .sensor_raw(sensor_raw),
        .temperature_c(temperature_c),
        .temperature_fraction(temperature_fraction),
        .temperature_negative(temperature_negative)
    );

    task check_temperature;
        input [15:0] raw;
        input signed [10:0] expected_c;
        input [3:0] expected_fraction;
        input expected_negative;
        begin
            sensor_raw = raw;
            #1;
            if ((temperature_c !== expected_c) ||
                (temperature_fraction !== expected_fraction) ||
                (temperature_negative !== expected_negative)) begin
                $display("FAIL: raw=%h gave sign=%b, %0d + %0d/16 C; expected sign=%b, %0d + %0d/16 C",
                         raw, temperature_negative,
                         temperature_c, temperature_fraction,
                         expected_negative,
                         expected_c, expected_fraction);
                $finish;
            end
        end
    endtask

    initial begin
        check_temperature(16'h0000, 0, 0, 0);
        check_temperature(16'h0C80, 25, 0, 0);
        check_temperature(16'h0CC0, 25, 8, 0);
        check_temperature(16'h0C78, 24, 15, 0);
        check_temperature(16'hFB00, -10, 0, 1);
        check_temperature(16'hFAC0, -10, 8, 1);
        check_temperature(16'h8000, -256, 0, 1);
        check_temperature(16'hFF80, -1, 0, 1);
        check_temperature(16'hFFC0, 0, 8, 1);
        $display("PASS: temperature_converter signed and fractional cases");
        $finish;
    end

endmodule
