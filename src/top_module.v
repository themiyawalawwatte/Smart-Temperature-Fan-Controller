`timescale 1ns / 1ps

// Nexys A7-100T top level.
// SW[0]=1 selects MANUAL; SW[7:1] selects 0..127 degrees C.
// The blue RGB LED output is also the fan PWM demonstration output.
module top_module #(
    parameter integer CLK_FREQ_HZ = 100000000,
    parameter integer I2C_FREQ_HZ = 100000,
    parameter integer POLL_INTERVAL_MS = 500,
    parameter integer PWM_FREQ_HZ = 1000,
    parameter integer DISPLAY_DIGIT_REFRESH_HZ = 1000,
    parameter [6:0] SENSOR_ADDRESS = 7'h48
) (
    input  wire       CLK100MHZ,
    input  wire       CPU_RESETN,
    input  wire [7:0] SW,
    output wire [15:0] LED,
    output wire       LED16_R,
    output wire       LED16_G,
    output wire       FAN_PWM,
    inout  wire       TMP_SCL,
    inout  wire       TMP_SDA,
    output wire [7:0] AN,
    output wire       CA,
    output wire       CB,
    output wire       CC,
    output wire       CD,
    output wire       CE,
    output wire       CF,
    output wire       CG,
    output wire       DP
);

    wire reset;
    wire [15:0] sensor_raw;
    wire sensor_valid;
    wire sensor_error;
    wire signed [10:0] sensor_temperature_c;
    wire [3:0] sensor_fraction;
    wire sensor_negative;
    wire signed [10:0] selected_temperature_c;
    wire selected_negative;
    wire selected_valid;
    wire [6:0] fan_percent;
    wire [6:0] segments_n;

    assign reset = ~CPU_RESETN;

    temperature_reader #(
        .CLK_FREQ_HZ(CLK_FREQ_HZ),
        .I2C_FREQ_HZ(I2C_FREQ_HZ),
        .POLL_INTERVAL_MS(POLL_INTERVAL_MS),
        .SENSOR_ADDRESS(SENSOR_ADDRESS)
    ) sensor_reader (
        .clk(CLK100MHZ),
        .reset(reset),
        .sensor_raw(sensor_raw),
        .data_valid(sensor_valid),
        .sensor_error(sensor_error),
        .scl(TMP_SCL),
        .sda(TMP_SDA)
    );

    temperature_converter converter (
        .sensor_raw(sensor_raw),
        .temperature_c(sensor_temperature_c),
        .temperature_fraction(sensor_fraction),
        .temperature_negative(sensor_negative)
    );

    input_selector selector (
        .manual_mode(SW[0]),
        .manual_temperature(SW[7:1]),
        .sensor_temperature_c(sensor_temperature_c),
        .sensor_fraction(sensor_fraction),
        .sensor_negative(sensor_negative),
        .sensor_valid(sensor_valid),
        .selected_temperature_c(selected_temperature_c),
        .selected_fraction(),
        .selected_negative(selected_negative),
        .selected_valid(selected_valid)
    );

    fan_controller controller (
        .temperature_c(selected_temperature_c),
        .fan_percent(fan_percent)
    );

    pwm_generator #(
        .CLK_FREQ_HZ(CLK_FREQ_HZ),
        .PWM_FREQ_HZ(PWM_FREQ_HZ)
    ) fan_pwm_generator (
        .clk(CLK100MHZ),
        .reset(reset),
        .fan_percent(fan_percent),
        .pwm_out(FAN_PWM)
    );

    led_controller fan_leds (
        .fan_percent(fan_percent),
        .leds(LED)
    );

    seven_segment #(
        .CLK_FREQ_HZ(CLK_FREQ_HZ),
        .DIGIT_REFRESH_HZ(DISPLAY_DIGIT_REFRESH_HZ)
    ) display (
        .clk(CLK100MHZ),
        .reset(reset),
        .temperature_c(selected_temperature_c),
        .temperature_negative(selected_negative),
        .fan_percent(fan_percent),
        .anodes_n(AN),
        .segments_n(segments_n),
        .decimal_point_n(DP)
    );

    assign {CG, CF, CE, CD, CC, CB, CA} = segments_n;
    assign LED16_R = sensor_error && !SW[0];
    assign LED16_G = selected_valid && !SW[0];

endmodule
