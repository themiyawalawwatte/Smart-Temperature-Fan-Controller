`timescale 1ns / 1ps

module tb_temperature_reader;

    reg clk;
    reg reset;
    wire [15:0] sensor_raw;
    wire data_valid;
    wire sensor_error;
    tri1 scl;
    tri1 sda;

    reg slave_drive_low;
    reg active;
    reg ack_due;
    reg ack_active;
    reg read_mode;
    integer rx_bits;
    integer rx_byte_index;
    integer nack_byte;
    integer read_index;
    integer read_byte;
    reg [7:0] rx_shift;
    reg protocol_error;
    reg [15:0] mock_temperature;

    assign sda = slave_drive_low ? 1'b0 : 1'bz;

    temperature_reader #(
        .CLK_FREQ_HZ(1000000),
        .I2C_FREQ_HZ(100000),
        .POLL_INTERVAL_MS(1),
        .SENSOR_ADDRESS(7'h48)
    ) dut (
        .clk(clk),
        .reset(reset),
        .sensor_raw(sensor_raw),
        .data_valid(data_valid),
        .sensor_error(sensor_error),
        .scl(scl),
        .sda(sda)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    initial begin
        slave_drive_low = 1'b0;
        active = 1'b0;
        ack_due = 1'b0;
        ack_active = 1'b0;
        read_mode = 1'b0;
        rx_bits = 0;
        rx_byte_index = 0;
        rx_shift = 8'd0;
        protocol_error = 1'b0;
        nack_byte = -1;
        read_index = 7;
        read_byte = 0;
        mock_temperature = 16'h0C80;
        reset = 1'b1;
        repeat (3) @(negedge clk);
        reset = 1'b0;

        wait (data_valid);
        if (sensor_raw !== mock_temperature) begin
            $display("FAIL: reader returned %h, expected %h",
                     sensor_raw, mock_temperature);
            $finish;
        end
        if (protocol_error) begin
            $display("FAIL: unexpected I2C address or register sequence");
            $finish;
        end

        // NACK the next device-address byte and confirm the error is surfaced.
        nack_byte = 0;
        wait (sensor_error);
        $display("PASS: temperature_reader register read and NACK handling");
        $finish;
    end

    // Detect START and repeated START. Preserve the byte sequence on restart.
    always @(negedge sda) begin
        if (scl === 1'b1) begin
            if (!active)
                rx_byte_index = 0;
            active = 1'b1;
            rx_bits = 0;
            ack_due = 1'b0;
            ack_active = 1'b0;
            read_mode = 1'b0;
            rx_shift = 8'd0;
            slave_drive_low = 1'b0;
        end
    end

    // A STOP ends a transaction and releases the mock slave's SDA driver.
    always @(posedge sda) begin
        if (scl === 1'b1) begin
            active = 1'b0;
            read_mode = 1'b0;
            slave_drive_low = 1'b0;
        end
    end

    always @(posedge scl) begin
        if (active) begin
            if (read_mode) begin
                if (read_index < 8) begin
                    if (read_index == 0)
                        read_index = 8;
                    else
                        read_index = read_index - 1;
                end else if (read_index == 8) begin
                    read_index = 9;
                end
            end else if (!ack_active) begin
                rx_shift = {rx_shift[6:0], sda};
                rx_bits = rx_bits + 1;
                if (rx_bits == 8) begin
                    rx_bits = 0;
                    case (rx_byte_index)
                        0: if (rx_shift !== 8'h90) protocol_error = 1'b1;
                        1: if (rx_shift !== 8'h00) protocol_error = 1'b1;
                        2: if (rx_shift !== 8'h91) protocol_error = 1'b1;
                        default: protocol_error = 1'b1;
                    endcase
                    rx_byte_index = rx_byte_index + 1;
                    ack_due = 1'b1;
                end
            end
        end
    end

    always @(negedge scl) begin
        if (active) begin
            if (ack_due) begin
                slave_drive_low = ((rx_byte_index - 1) != nack_byte);
                ack_due = 1'b0;
                ack_active = 1'b1;
            end else if (ack_active) begin
                slave_drive_low = 1'b0;
                ack_active = 1'b0;
                if (rx_byte_index == 3 && nack_byte != 2) begin
                    read_mode = 1'b1;
                    read_index = 7;
                    read_byte = 0;
                    slave_drive_low = ~mock_temperature[15];
                end
            end else if (read_mode) begin
                if (read_index < 8) begin
                    if (read_byte == 0)
                        slave_drive_low = ~mock_temperature[8 + read_index];
                    else
                        slave_drive_low = ~mock_temperature[read_index];
                end else if (read_index == 8) begin
                    // Release SDA for the master's ACK/NACK bit.
                    slave_drive_low = 1'b0;
                end else if (read_index == 9) begin
                    if (read_byte == 0) begin
                        read_byte = 1;
                        read_index = 7;
                        slave_drive_low = ~mock_temperature[7];
                    end else begin
                        read_mode = 1'b0;
                        slave_drive_low = 1'b0;
                    end
                end
            end
        end
    end

endmodule
