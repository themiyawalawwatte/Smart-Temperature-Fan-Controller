`timescale 1ns / 1ps

// Converts the ADT7420's 16-bit temperature register into Celsius.
// In 13-bit mode the temperature is left-aligned: 1 degree is 16 counts in
// bits [15:3], or 128 counts in the complete 16-bit register word.
// temperature_fraction is an unsigned magnitude in sixteenths of a degree;
// for example, temperature_c=-10 and temperature_fraction=8 means -10.5 C.
module temperature_converter (
    input  wire [15:0]      sensor_raw,
    output wire signed [10:0] temperature_c,
    output wire [3:0]       temperature_fraction,
    output wire             temperature_negative
);

    wire signed [16:0] signed_raw;
    wire [16:0] absolute_raw;
    wire signed [16:0] whole_degrees;

    assign signed_raw = {sensor_raw[15], sensor_raw};
    assign absolute_raw = signed_raw[16]
                        ? (~signed_raw + 17'd1)
                        : signed_raw[16:0];

    // Signed division truncates toward zero, which pairs with the absolute
    // fraction output to represent negative fractional temperatures correctly.
    assign whole_degrees = signed_raw / 17'sd128;
    assign temperature_c = whole_degrees[10:0];
    assign temperature_fraction = (absolute_raw % 17'd128) / 17'd8;
    assign temperature_negative = sensor_raw[15];

endmodule
