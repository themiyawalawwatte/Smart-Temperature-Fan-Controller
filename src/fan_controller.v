`timescale 1ns / 1ps

// Maps a signed whole-degree Celsius temperature to one of five fan speeds.
// The thresholds are parameters so they are easy to adjust for a demonstration.
module fan_controller #(
    parameter integer THRESHOLD_25 = 30,
    parameter integer THRESHOLD_50 = 35,
    parameter integer THRESHOLD_75 = 40,
    parameter integer THRESHOLD_100 = 45
) (
    input  wire signed [10:0] temperature_c,
    output reg         [6:0]  fan_percent
);

    always @* begin
        if (temperature_c < THRESHOLD_25)
            fan_percent = 7'd0;
        else if (temperature_c < THRESHOLD_50)
            fan_percent = 7'd25;
        else if (temperature_c < THRESHOLD_75)
            fan_percent = 7'd50;
        else if (temperature_c < THRESHOLD_100)
            fan_percent = 7'd75;
        else
            fan_percent = 7'd100;
    end

endmodule
