`timescale 1ns / 1ps

// Generates a PWM signal from the input clock. fan_percent is clamped at 100.
// reset is synchronous and active high.
module pwm_generator #(
    parameter integer CLK_FREQ_HZ = 100000000,
    parameter integer PWM_FREQ_HZ = 1000
) (
    input  wire       clk,
    input  wire       reset,
    input  wire [6:0] fan_percent,
    output reg        pwm_out
);

    localparam integer PWM_PERIOD = CLK_FREQ_HZ / PWM_FREQ_HZ;
    localparam integer COUNTER_WIDTH = (PWM_PERIOD > 1) ? $clog2(PWM_PERIOD) : 1;

    reg [COUNTER_WIDTH-1:0] pwm_counter;
    integer duty_count;

    // Keep the arithmetic wide enough for the period and percentage product.
    always @* begin
        if (fan_percent >= 7'd100)
            duty_count = PWM_PERIOD;
        else
            duty_count = (PWM_PERIOD * fan_percent) / 100;
    end

    always @(posedge clk) begin
        if (reset) begin
            pwm_counter <= {COUNTER_WIDTH{1'b0}};
            pwm_out <= 1'b0;
        end else begin
            if (pwm_counter >= PWM_PERIOD - 1)
                pwm_counter <= {COUNTER_WIDTH{1'b0}};
            else
                pwm_counter <= pwm_counter + 1'b1;

            if (duty_count == 0)
                pwm_out <= 1'b0;
            else if (duty_count >= PWM_PERIOD)
                pwm_out <= 1'b1;
            else
                pwm_out <= (pwm_counter < duty_count);
        end
    end

endmodule
