`timescale 1ns / 1ps

module bell_synthesizer
    (
        input wire sys_clk,
        input wire sys_rst_n,
        input wire sample_en,
        input wire note_trigger,
        input wire [15:0] note_freq,

        output wire signed [23:0] sample_out
    );

    localparam [23:0] INITIAL_AMPLITUDE = 24'd3000000;
    localparam [31:0] PHASE_SCALE = 32'd89478;

    reg [31:0] phase_acc;
    reg [23:0] amplitude;
    reg [5:0] decay_count;
    reg note_active;

    wire [31:0] phase_step;
    wire [22:0] triangle_value;
    wire signed [23:0] triangle_signed;
    wire signed [48:0] scaled_sample;

    // Calculate the phase increment for the requested frequency.
    // Uses a 48 kHz sample rate and a 32-bit phase accumulator.
    assign phase_step = note_freq * PHASE_SCALE;

    // Generate a triangle waveform from the phase accumulator.
    assign triangle_value = phase_acc[30] ?
                            ~phase_acc[29:7] : phase_acc[29:7];

    assign triangle_signed = phase_acc[31] ?
                             -$signed({1'b0, triangle_value}) :
                             $signed({1'b0, triangle_value});

    assign scaled_sample = triangle_signed * $signed({1'b0, amplitude});

    assign sample_out = note_active ?
                        (scaled_sample >>> 22) : 24'sd0;

    // Generate notes with a decaying amplitude.
    always @(posedge sys_clk)
        begin
            if (!sys_rst_n)
                begin
                    phase_acc <= 32'd0;
                    amplitude <= 24'd0;
                    decay_count <= 6'd0;
                    note_active <= 1'b0;
                end

            else if (note_trigger)
                begin
                    phase_acc <= 32'd0;
                    amplitude <= INITIAL_AMPLITUDE;
                    decay_count <= 6'd0;
                    note_active <= 1'b1;
                end

            else if (sample_en && note_active)
                begin
                    phase_acc <= phase_acc + phase_step;

                    if (decay_count == 6'd47)
                        begin
                            decay_count <= 6'd0;

                            if (amplitude > 24'd1000)
                                amplitude <= amplitude - (amplitude >> 7);

                            else
                                begin
                                    amplitude <= 24'd0;
                                    note_active <= 1'b0;
                                end
                        end

                    else
                        decay_count <= decay_count + 1'b1;
                end
        end

endmodule
