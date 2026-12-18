`timescale 1ns / 1ps

module kick_drum
    (
        input wire sys_clk,
        input wire sys_rst_n,
        input wire sample_en,
        input wire kick_trigger,

        output wire signed [23:0] sample_out
    );

    localparam [23:0] INITIAL_AMPLITUDE = 24'd3500000;
    localparam [31:0] INITIAL_PHASE_STEP = 32'd13421773;
    localparam [31:0] MIN_PHASE_STEP = 32'd4026532;

    reg [31:0] phase_acc;
    reg [31:0] phase_step;
    reg [23:0] amplitude;
    reg [5:0] decay_count;
    reg kick_active;

    wire signed [24:0] waveform;
    wire signed [48:0] scaled_sample;

    assign waveform = phase_acc[31] ?
                      -25'sd4194304 : 25'sd4194304;

    assign scaled_sample = waveform * $signed({1'b0, amplitude});

    assign sample_out = kick_active ?
                        (scaled_sample >>> 22) : 24'sd0;

    // Generate a descending low-frequency tone.
    always @(posedge sys_clk)
        begin
            if (!sys_rst_n)
                begin
                    phase_acc <= 32'd0;
                    phase_step <= 32'd0;
                    amplitude <= 24'd0;
                    decay_count <= 6'd0;
                    kick_active <= 1'b0;
                end

            else if (kick_trigger)
                begin
                    phase_acc <= 32'd0;
                    phase_step <= INITIAL_PHASE_STEP;
                    amplitude <= INITIAL_AMPLITUDE;
                    decay_count <= 6'd0;
                    kick_active <= 1'b1;
                end

            else if (sample_en && kick_active)
                begin
                    phase_acc <= phase_acc + phase_step;

                    if (decay_count == 6'd47)
                        begin
                            decay_count <= 6'd0;

                            if (phase_step > MIN_PHASE_STEP)
                                phase_step <= phase_step -
                                              (phase_step >> 4);

                            if (amplitude > 24'd1000)
                                amplitude <= amplitude -
                                             (amplitude >> 4);

                            else
                                begin
                                    amplitude <= 24'd0;
                                    kick_active <= 1'b0;
                                end
                        end

                    else
                        decay_count <= decay_count + 1'b1;
                end
        end

endmodule
