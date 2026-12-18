`timescale 1ns / 1ps

module vitis_note_controller
    (
        input wire sys_clk,
        input wire sys_rst_n,
        input wire auto_note_trigger,
        input wire [15:0] auto_note_freq,
        input wire [15:0] vitis_note_freq,
        input wire [1:0] vitis_control,

        output reg note_trigger,
        output reg [15:0] note_freq,
        output wire vitis_ack
    );

    (* ASYNC_REG = "TRUE" *) reg [1:0] control_meta;
    (* ASYNC_REG = "TRUE" *) reg [1:0] control_sync;

    reg request_previous;
    reg ack_reg;

    wire vitis_mode;
    wire request_changed;

    assign vitis_mode = control_sync[0];
    assign request_changed = control_sync[1] != request_previous;
    assign vitis_ack = ack_reg;

    // Synchronize control signals into the audio clock domain.
    always @(posedge sys_clk)
        begin
            if (!sys_rst_n)
                begin
                    control_meta <= 2'b00;
                    control_sync <= 2'b00;
                end

            else
                begin
                    control_meta <= vitis_control;
                    control_sync <= control_meta;
                end
        end

    // Select automatic playback or Vitis-controlled notes.
    always @(posedge sys_clk)
        begin
            if (!sys_rst_n)
                begin
                    note_trigger <= 1'b0;
                    note_freq <= 16'd440;
                    request_previous <= 1'b0;
                    ack_reg <= 1'b0;
                end

            else
                begin
                    note_trigger <= 1'b0;

                    if (vitis_mode)
                        begin
                            if (request_changed)
                                begin
                                    note_freq <= vitis_note_freq;
                                    note_trigger <= 1'b1;
                                    request_previous <= control_sync[1];
                                    ack_reg <= control_sync[1];
                                end
                        end

                    else
                        begin
                            note_freq <= auto_note_freq;
                            note_trigger <= auto_note_trigger;
                            request_previous <= control_sync[1];
                            ack_reg <= control_sync[1];
                        end
                end
        end

endmodule
