`timescale 1ns / 1ps

module song_sequencer
    (
        input wire sys_clk,
        input wire sys_rst_n,
        input wire sample_en,

        output reg note_trigger,
        output reg [15:0] note_freq,
        output reg kick_trigger,
        output reg clap_trigger,
        output reg hihat_trigger
    );

    localparam integer SAMPLES_PER_STEP = 6000;

    reg [12:0] sample_count;
    reg [5:0] step_count;

    // Advance the sequence at 120 BPM using 16th notes.
    always @(posedge sys_clk)
        begin
            if (!sys_rst_n)
                begin
                    sample_count <= 13'd0;
                    step_count <= 6'd0;
                    note_trigger <= 1'b0;
                    note_freq <= 16'd0;
                    kick_trigger <= 1'b0;
                    clap_trigger <= 1'b0;
                    hihat_trigger <= 1'b0;
                end

            else
                begin
                    note_trigger <= 1'b0;
                    kick_trigger <= 1'b0;
                    clap_trigger <= 1'b0;
                    hihat_trigger <= 1'b0;

                    if (sample_en)
                        begin
                            if (sample_count == SAMPLES_PER_STEP - 1)
                                begin
                                    sample_count <= 13'd0;
                                    step_count <= step_count + 1'b1;

                                    // Kick on beats 1 and 3.
                                    if (step_count[3:0] == 4'd0 ||
                                        step_count[3:0] == 4'd8)
                                        kick_trigger <= 1'b1;

                                    // Clap on beats 2 and 4.
                                    if (step_count[3:0] == 4'd4 ||
                                        step_count[3:0] == 4'd12)
                                        clap_trigger <= 1'b1;

                                    // Hi-hat on every eighth note.
                                    if (step_count[0] == 1'b0)
                                        hihat_trigger <= 1'b1;

                                    // Bell melody.
                                    case (step_count)
                                        6'd0, 6'd32:
                                            begin
                                                note_freq <= 16'd440;
                                                note_trigger <= 1'b1;
                                            end

                                        6'd4, 6'd36:
                                            begin
                                                note_freq <= 16'd523;
                                                note_trigger <= 1'b1;
                                            end

                                        6'd8, 6'd40:
                                            begin
                                                note_freq <= 16'd659;
                                                note_trigger <= 1'b1;
                                            end

                                        6'd12, 6'd44:
                                            begin
                                                note_freq <= 16'd523;
                                                note_trigger <= 1'b1;
                                            end

                                        6'd16, 6'd48:
                                            begin
                                                note_freq <= 16'd392;
                                                note_trigger <= 1'b1;
                                            end

                                        6'd20, 6'd52:
                                            begin
                                                note_freq <= 16'd440;
                                                note_trigger <= 1'b1;
                                            end

                                        6'd24, 6'd56:
                                            begin
                                                note_freq <= 16'd523;
                                                note_trigger <= 1'b1;
                                            end

                                        6'd28, 6'd60:
                                            begin
                                                note_freq <= 16'd587;
                                                note_trigger <= 1'b1;
                                            end

                                        default:
                                            begin
                                                note_trigger <= 1'b0;
                                            end
                                    endcase
                                end

                            else
                                sample_count <= sample_count + 1'b1;
                        end
                end
        end

endmodule
