`timescale 1ns / 1ps

// Lights a 16-LED bar proportional to the requested fan percentage.
module led_controller (
    input  wire [6:0] fan_percent,
    output reg  [15:0] leds
);

    integer led_index;

    always @* begin
        for (led_index = 0; led_index < 16; led_index = led_index + 1) begin
            if ((fan_percent * 16) >= ((led_index + 1) * 100))
                leds[led_index] = 1'b1;
            else
                leds[led_index] = 1'b0;
        end
    end

endmodule
