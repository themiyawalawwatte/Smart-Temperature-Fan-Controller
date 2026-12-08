`timescale 1ns / 1ps

// Periodically reads the ADT7420 temperature register (0x00).
// The sensor powers up in continuous-conversion mode, so no configuration
// write is required for basic temperature monitoring.
module temperature_reader #(
    parameter integer CLK_FREQ_HZ = 100000000,
    parameter integer I2C_FREQ_HZ = 100000,
    parameter integer POLL_INTERVAL_MS = 500,
    parameter [6:0] SENSOR_ADDRESS = 7'h48
) (
    input  wire        clk,
    input  wire        reset,
    output reg  [15:0] sensor_raw,
    output reg         data_valid,
    output reg         sensor_error,
    inout  wire        scl,
    inout  wire        sda
);

    localparam integer POLL_CYCLES =
        (CLK_FREQ_HZ / 1000) * POLL_INTERVAL_MS;

    reg [31:0] poll_counter;
    reg        master_start;
    reg [1:0]  reader_state;
    wire [15:0] master_data;
    wire        master_done;
    wire        master_ack_error;

    localparam [1:0] WAIT_INTERVAL = 2'd0,
                     START_READ    = 2'd1,
                     WAIT_READ     = 2'd2;

    i2c_master #(
        .CLK_FREQ_HZ(CLK_FREQ_HZ),
        .I2C_FREQ_HZ(I2C_FREQ_HZ)
    ) sensor_i2c (
        .clk(clk),
        .reset(reset),
        .start(master_start),
        .device_address(SENSOR_ADDRESS),
        .register_address(8'h00),
        .read_data(master_data),
        .busy(),
        .done(master_done),
        .ack_error(master_ack_error),
        .scl(scl),
        .sda(sda)
    );

    always @(posedge clk) begin
        if (reset) begin
            poll_counter <= 32'd0;
            master_start <= 1'b0;
            reader_state <= WAIT_INTERVAL;
            sensor_raw <= 16'd0;
            data_valid <= 1'b0;
            sensor_error <= 1'b0;
        end else begin
            master_start <= 1'b0;

            case (reader_state)
                WAIT_INTERVAL: begin
                    if (poll_counter >= POLL_CYCLES - 1) begin
                        poll_counter <= 32'd0;
                        reader_state <= START_READ;
                    end else begin
                        poll_counter <= poll_counter + 1'b1;
                    end
                end
                START_READ: begin
                    master_start <= 1'b1;
                    reader_state <= WAIT_READ;
                end
                WAIT_READ: begin
                    if (master_done) begin
                        if (!master_ack_error) begin
                            sensor_raw <= master_data;
                            data_valid <= 1'b1;
                            sensor_error <= 1'b0;
                        end else begin
                            sensor_error <= 1'b1;
                        end
                        reader_state <= WAIT_INTERVAL;
                    end
                end
                default: begin
                    reader_state <= WAIT_INTERVAL;
                    poll_counter <= 32'd0;
                    sensor_error <= 1'b1;
                end
            endcase
        end
    end

endmodule
