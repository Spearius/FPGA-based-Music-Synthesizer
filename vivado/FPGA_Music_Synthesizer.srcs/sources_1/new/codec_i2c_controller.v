`timescale 1ns / 1ps

module codec_i2c_controller
    (
        input wire sys_clk,
        input wire sys_rst_n,

        output reg i2c_scl,
        inout wire i2c_sda,
        output reg codec_ready,
        output reg codec_error
    );

    parameter CLK_FREQ = 50000000;
    parameter I2C_FREQ = 100000;

    localparam DIVIDER = CLK_FREQ / (I2C_FREQ * 4);

    localparam IDLE = 4'd0;
    localparam START = 4'd1;
    localparam SET_BIT = 4'd2;
    localparam SCL_HIGH = 4'd3;
    localparam SCL_LOW = 4'd4;
    localparam ACK_SETUP = 4'd5;
    localparam ACK_HIGH = 4'd6;
    localparam ACK_LOW = 4'd7;
    localparam STOP_LOW = 4'd8;
    localparam STOP_HIGH = 4'd9;
    localparam STOP_RELEASE = 4'd10;
    localparam NEXT_REG = 4'd11;
    localparam DONE = 4'd12;
    localparam ERROR = 4'd13;

    reg [3:0] state;
    reg [15:0] clk_count;
    reg [15:0] startup_count;
    reg [3:0] reg_index;
    reg [1:0] byte_index;
    reg [2:0] bit_index;
    reg [7:0] tx_byte;
    reg [15:0] codec_command;
    reg sda_drive_low;

    wire sda_in;

    assign i2c_sda = sda_drive_low ? 1'b0 : 1'bz;
    assign sda_in = i2c_sda;

    // Select the codec register and value for each startup command.
    always @(*)
        begin
            case (reg_index)
                4'd0: codec_command = {7'h0F, 9'h000};
                4'd1: codec_command = {7'h06, 9'h003};
                4'd2: codec_command = {7'h00, 9'h050};
                4'd3: codec_command = {7'h01, 9'h050};
                4'd4: codec_command = {7'h02, 9'h055};      // Left headphone volume.
                4'd5: codec_command = {7'h03, 9'h055};      // Right headphone volume.
                4'd6: codec_command = {7'h04, 9'h010};
                4'd7: codec_command = {7'h05, 9'h000};
                4'd8: codec_command = {7'h07, 9'h00A};
                4'd9: codec_command = {7'h08, 9'h000};
                4'd10: codec_command = {7'h09, 9'h001};

                default: codec_command = 16'd0;
            endcase
        end

    // Choose the three bytes needed for each I2C register write.
    always @(*)
        begin
            case (byte_index)
                2'd0: tx_byte = 8'h34;
                2'd1: tx_byte = codec_command[15:8];
                2'd2: tx_byte = codec_command[7:0];

                default: tx_byte = 8'd0;
            endcase
        end

    // Generate I2C timing from the system clock.
    always @(posedge sys_clk)
        begin
            if (!sys_rst_n)
                begin
                    state <= IDLE;
                    clk_count <= 16'd0;
                    startup_count <= 16'd0;
                    reg_index <= 4'd0;
                    byte_index <= 2'd0;
                    bit_index <= 3'd7;
                    i2c_scl <= 1'b1;
                    sda_drive_low <= 1'b0;
                    codec_ready <= 1'b0;
                    codec_error <= 1'b0;
                end

            else if (clk_count < DIVIDER - 1)
                clk_count <= clk_count + 1'b1;

            else
                begin
                    clk_count <= 16'd0;

                    case (state)
                        IDLE:
                            begin
                                i2c_scl <= 1'b1;
                                sda_drive_low <= 1'b0;

                                if (startup_count < 16'd1000)
                                    startup_count <= startup_count + 1'b1;

                                else
                                    state <= START;
                            end

                        START:
                            begin
                                i2c_scl <= 1'b1;
                                sda_drive_low <= 1'b1;
                                byte_index <= 2'd0;
                                bit_index <= 3'd7;
                                state <= SET_BIT;
                            end

                        SET_BIT:
                            begin
                                i2c_scl <= 1'b0;
                                sda_drive_low <= ~tx_byte[bit_index];
                                state <= SCL_HIGH;
                            end

                        SCL_HIGH:
                            begin
                                i2c_scl <= 1'b1;
                                state <= SCL_LOW;
                            end

                        SCL_LOW:
                            begin
                                i2c_scl <= 1'b0;

                                if (bit_index == 3'd0)
                                    state <= ACK_SETUP;

                                else
                                    begin
                                        bit_index <= bit_index - 1'b1;
                                        state <= SET_BIT;
                                    end
                            end

                        ACK_SETUP:
                            begin
                                i2c_scl <= 1'b0;
                                sda_drive_low <= 1'b0;
                                state <= ACK_HIGH;
                            end

                        ACK_HIGH:
                            begin
                                i2c_scl <= 1'b1;

                                if (sda_in)
                                    begin
                                        codec_error <= 1'b1;
                                        state <= ERROR;
                                    end

                                else
                                    state <= ACK_LOW;
                            end

                        ACK_LOW:
                            begin
                                i2c_scl <= 1'b0;

                                if (byte_index == 2'd2)
                                    state <= STOP_LOW;

                                else
                                    begin
                                        byte_index <= byte_index + 1'b1;
                                        bit_index <= 3'd7;
                                        state <= SET_BIT;
                                    end
                            end

                        STOP_LOW:
                            begin
                                i2c_scl <= 1'b0;
                                sda_drive_low <= 1'b1;
                                state <= STOP_HIGH;
                            end

                        STOP_HIGH:
                            begin
                                i2c_scl <= 1'b1;
                                state <= STOP_RELEASE;
                            end

                        STOP_RELEASE:
                            begin
                                sda_drive_low <= 1'b0;
                                state <= NEXT_REG;
                            end

                        NEXT_REG:
                            begin
                                if (reg_index == 4'd10)
                                    state <= DONE;

                                else
                                    begin
                                        reg_index <= reg_index + 1'b1;
                                        state <= START;
                                    end
                            end

                        DONE:
                            begin
                                codec_ready <= 1'b1;
                                i2c_scl <= 1'b1;
                                sda_drive_low <= 1'b0;
                            end

                        ERROR:
                            begin
                                codec_ready <= 1'b0;
                                i2c_scl <= 1'b1;
                                sda_drive_low <= 1'b0;
                            end

                        default:
                            state <= IDLE;
                    endcase
                end
        end

endmodule
