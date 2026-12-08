`timescale 1ns / 1ps

// Selects the measured sensor value in AUTO mode or a switch-set temperature
// in MANUAL mode. Manual temperature is unsigned whole degrees Celsius.
module input_selector (
    input  wire               manual_mode,
    input  wire [6:0]         manual_temperature,
    input  wire signed [10:0] sensor_temperature_c,
    input  wire [3:0]         sensor_fraction,
    input  wire               sensor_negative,
    input  wire               sensor_valid,
    output reg  signed [10:0] selected_temperature_c,
    output reg  [3:0]         selected_fraction,
    output reg                selected_negative,
    output reg                selected_valid
);

    always @* begin
        if (manual_mode) begin
            selected_temperature_c = {4'b0000, manual_temperature};
            selected_fraction = 4'd0;
            selected_negative = 1'b0;
            selected_valid = 1'b1;
        end else begin
            selected_temperature_c = sensor_temperature_c;
            selected_fraction = sensor_fraction;
            selected_negative = sensor_negative;
            selected_valid = sensor_valid;
        end
    end

endmodule
