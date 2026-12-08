`timescale 1ns / 1ps

// Reads one 16-bit register using the standard I2C register-read sequence:
// START, address+write, register, repeated START, address+read, two data bytes,
// master ACK after byte 1, master NACK after byte 2, STOP.
// Both bus pins are open-drain: the master drives only zero or releases the pin.
module i2c_master #(
    parameter integer CLK_FREQ_HZ = 100000000,
    parameter integer I2C_FREQ_HZ = 100000,
    parameter integer HALF_PERIOD_DIV = CLK_FREQ_HZ / (I2C_FREQ_HZ * 2)
) (
    input  wire        clk,
    input  wire        reset,
    input  wire        start,
    input  wire [6:0]  device_address,
    input  wire [7:0]  register_address,
    output reg  [15:0] read_data,
    output reg         busy,
    output reg         done,
    output reg         ack_error,
    inout  wire        scl,
    inout  wire        sda
);

    localparam [3:0] IDLE          = 4'd0,
                     START_HIGH    = 4'd1,
                     START_ASSERT  = 4'd2,
                     TX_LOW        = 4'd3,
                     TX_HIGH       = 4'd4,
                     ACK_LOW       = 4'd5,
                     ACK_HIGH      = 4'd6,
                     RESTART_LOW   = 4'd7,
                     RESTART_HIGH  = 4'd8,
                     RESTART_ASSERT= 4'd9,
                     RX_LOW        = 4'd10,
                     RX_HIGH       = 4'd11,
                     MASTER_ACK_LOW= 4'd12,
                     MASTER_ACK_HIGH=4'd13,
                     STOP_LOW      = 4'd14,
                     STOP_HIGH     = 4'd15;

    reg [3:0] state;
    reg [3:0] phase;
    reg [7:0] tx_shift;
    reg [7:0] rx_shift;
    reg [2:0] bit_count;
    reg       rx_byte_index;
    reg [31:0] divider_count;
    reg       scl_drive_low;
    reg       sda_drive_low;

    assign scl = scl_drive_low ? 1'b0 : 1'bz;
    assign sda = sda_drive_low ? 1'b0 : 1'bz;

    always @* begin
        scl_drive_low = 1'b0;
        sda_drive_low = 1'b0;

        case (state)
            START_ASSERT, RESTART_ASSERT: begin
                sda_drive_low = 1'b1;
            end
            TX_LOW, TX_HIGH: begin
                scl_drive_low = (state == TX_LOW);
                sda_drive_low = ~tx_shift[bit_count];
            end
            ACK_LOW, ACK_HIGH: begin
                scl_drive_low = (state == ACK_LOW);
            end
            RESTART_LOW: begin
                scl_drive_low = 1'b1;
            end
            RX_LOW, RX_HIGH: begin
                scl_drive_low = (state == RX_LOW);
            end
            MASTER_ACK_LOW, MASTER_ACK_HIGH: begin
                scl_drive_low = (state == MASTER_ACK_LOW);
                // ACK the first received byte; NACK the final byte.
                sda_drive_low = (rx_byte_index == 1'b0);
            end
            STOP_LOW: begin
                scl_drive_low = 1'b1;
                sda_drive_low = 1'b1;
            end
            STOP_HIGH: begin
                sda_drive_low = 1'b1;
            end
            default: begin
                // IDLE and START_HIGH release both bus lines.
            end
        endcase
    end

    always @(posedge clk) begin
        if (reset) begin
            state <= IDLE;
            phase <= 4'd0;
            tx_shift <= 8'd0;
            rx_shift <= 8'd0;
            bit_count <= 3'd0;
            rx_byte_index <= 1'b0;
            divider_count <= 32'd0;
            read_data <= 16'd0;
            busy <= 1'b0;
            done <= 1'b0;
            ack_error <= 1'b0;
        end else begin
            done <= 1'b0;

            if (state == IDLE) begin
                divider_count <= 32'd0;
                if (start && !busy) begin
                    busy <= 1'b1;
                    ack_error <= 1'b0;
                    read_data <= 16'd0;
                    phase <= 4'd0;
                    tx_shift <= {device_address, 1'b0};
                    bit_count <= 3'd7;
                    state <= START_HIGH;
                end
            end else if (divider_count >= HALF_PERIOD_DIV - 1) begin
                divider_count <= 32'd0;
                case (state)
                    START_HIGH: state <= START_ASSERT;
                    START_ASSERT: state <= TX_LOW;
                    TX_LOW: state <= TX_HIGH;
                    TX_HIGH: begin
                        if (bit_count == 3'd0)
                            state <= ACK_LOW;
                        else begin
                            bit_count <= bit_count - 1'b1;
                            state <= TX_LOW;
                        end
                    end
                    ACK_LOW: state <= ACK_HIGH;
                    ACK_HIGH: begin
                        if (sda !== 1'b0) begin
                            ack_error <= 1'b1;
                            state <= STOP_LOW;
                        end else begin
                            case (phase)
                                4'd0: begin
                                    phase <= 4'd1;
                                    tx_shift <= register_address;
                                    bit_count <= 3'd7;
                                    state <= TX_LOW;
                                end
                                4'd1: state <= RESTART_LOW;
                                4'd2: begin
                                    rx_byte_index <= 1'b0;
                                    rx_shift <= 8'd0;
                                    bit_count <= 3'd7;
                                    state <= RX_LOW;
                                end
                                default: state <= STOP_LOW;
                            endcase
                        end
                    end
                    RESTART_LOW: state <= RESTART_HIGH;
                    RESTART_HIGH: state <= RESTART_ASSERT;
                    RESTART_ASSERT: begin
                        tx_shift <= {device_address, 1'b1};
                        bit_count <= 3'd7;
                        phase <= 4'd2;
                        state <= TX_LOW;
                    end
                    RX_LOW: state <= RX_HIGH;
                    RX_HIGH: begin
                        rx_shift <= {rx_shift[6:0], sda};
                        if (bit_count == 3'd0)
                            state <= MASTER_ACK_LOW;
                        else begin
                            bit_count <= bit_count - 1'b1;
                            state <= RX_LOW;
                        end
                    end
                    MASTER_ACK_LOW: state <= MASTER_ACK_HIGH;
                    MASTER_ACK_HIGH: begin
                        if (rx_byte_index == 1'b0) begin
                            read_data[15:8] <= rx_shift;
                            rx_byte_index <= 1'b1;
                            rx_shift <= 8'd0;
                            bit_count <= 3'd7;
                            state <= RX_LOW;
                        end else begin
                            read_data[7:0] <= rx_shift;
                            state <= STOP_LOW;
                        end
                    end
                    STOP_LOW: state <= STOP_HIGH;
                    STOP_HIGH: begin
                        state <= IDLE;
                        busy <= 1'b0;
                        done <= 1'b1;
                    end
                    default: begin
                        state <= IDLE;
                        busy <= 1'b0;
                        ack_error <= 1'b1;
                    end
                endcase
            end else begin
                divider_count <= divider_count + 1'b1;
            end
        end
    end

endmodule
