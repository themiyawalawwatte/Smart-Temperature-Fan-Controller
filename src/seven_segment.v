`timescale 1ns / 1ps

// Multiplexes the eight active-low Nexys A7 digits. The leftmost four digits
// alternate every second between Celsius ("C 25", "-10C") and fan percent
// ("P 25", "P100"); the four rightmost digits are blank.
module seven_segment #(
    parameter integer CLK_FREQ_HZ = 100000000,
    parameter integer DIGIT_REFRESH_HZ = 1000
) (
    input  wire               clk,
    input  wire               reset,
    input  wire signed [10:0] temperature_c,
    input  wire               temperature_negative,
    input  wire [6:0]         fan_percent,
    output reg  [7:0]         anodes_n,
    output reg  [6:0]         segments_n,
    output reg                decimal_point_n
);

    localparam integer SCAN_DIV =
        CLK_FREQ_HZ / (DIGIT_REFRESH_HZ * 8);

    reg [31:0] scan_counter;
    reg [31:0] display_counter;
    reg [2:0] digit_index;
    reg       show_fan;
    reg [3:0] character;
    integer temperature_magnitude;
    integer hundreds;
    integer tens;
    integer ones;
    integer fan_hundreds;
    integer fan_tens;
    integer fan_ones;

    localparam [3:0] CHAR_C = 4'hA,
                     CHAR_P = 4'hB,
                     CHAR_MINUS = 4'hC,
                     CHAR_BLANK = 4'hD;

    always @(posedge clk) begin
        if (reset) begin
            scan_counter <= 32'd0;
            display_counter <= 32'd0;
            digit_index <= 3'd0;
            show_fan <= 1'b0;
        end else begin
            if (scan_counter >= SCAN_DIV - 1) begin
                scan_counter <= 32'd0;
                digit_index <= digit_index + 1'b1;
            end else begin
                scan_counter <= scan_counter + 1'b1;
            end

            if (display_counter >= CLK_FREQ_HZ - 1) begin
                display_counter <= 32'd0;
                show_fan <= ~show_fan;
            end else begin
                display_counter <= display_counter + 1'b1;
            end
        end
    end

    always @* begin
        temperature_magnitude = (temperature_c < 0)
                              ? -temperature_c : temperature_c;
        hundreds = (temperature_magnitude / 100) % 10;
        tens = (temperature_magnitude / 10) % 10;
        ones = temperature_magnitude % 10;
        fan_hundreds = (fan_percent / 100) % 10;
        fan_tens = (fan_percent / 10) % 10;
        fan_ones = fan_percent % 10;
        character = CHAR_BLANK;

        if (digit_index >= 3'd4) begin
            if (digit_index == 3'd7) begin
                if (show_fan)
                    character = CHAR_P;
                else if (temperature_negative)
                    character = CHAR_MINUS;
                else
                    character = CHAR_C;
            end else if (show_fan) begin
                case (digit_index)
                    3'd6: character = fan_hundreds;
                    3'd5: character = fan_tens;
                    3'd4: character = fan_ones;
                    default: character = CHAR_BLANK;
                endcase
            end else if (temperature_negative) begin
                case (digit_index)
                    3'd6: character = (temperature_magnitude >= 10)
                                    ? tens : CHAR_BLANK;
                    3'd5: character = ones;
                    3'd4: character = CHAR_C;
                    default: character = CHAR_BLANK;
                endcase
            end else begin
                case (digit_index)
                    3'd6: character = (temperature_magnitude >= 100)
                                    ? hundreds : CHAR_BLANK;
                    3'd5: character = (temperature_magnitude >= 10)
                                    ? tens : CHAR_BLANK;
                    3'd4: character = ones;
                    default: character = CHAR_BLANK;
                endcase
            end
        end

        anodes_n = ~(8'b00000001 << digit_index);
        decimal_point_n = 1'b1;
        case (character)
            4'd0: segments_n = 7'b0000001;
            4'd1: segments_n = 7'b1001111;
            4'd2: segments_n = 7'b0010010;
            4'd3: segments_n = 7'b0000110;
            4'd4: segments_n = 7'b1001100;
            4'd5: segments_n = 7'b0100100;
            4'd6: segments_n = 7'b0100000;
            4'd7: segments_n = 7'b0001111;
            4'd8: segments_n = 7'b0000000;
            4'd9: segments_n = 7'b0000100;
            CHAR_C: segments_n = 7'b0110001;
            CHAR_P: segments_n = 7'b0011000;
            CHAR_MINUS: segments_n = 7'b1111110;
            default: segments_n = 7'b1111111;
        endcase
    end

endmodule
