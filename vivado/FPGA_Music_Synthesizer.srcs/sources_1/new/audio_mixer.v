`timescale 1ns / 1ps

module audio_mixer
    (
        input wire signed [23:0] bell_sample,
        input wire signed [23:0] kick_sample,
        input wire signed [23:0] clap_sample,
        input wire signed [23:0] hihat_sample,

        output wire signed [23:0] mixed_sample
    );

    wire signed [25:0] bell_extended;
    wire signed [25:0] kick_extended;
    wire signed [25:0] clap_extended;
    wire signed [25:0] hihat_extended;
    wire signed [25:0] mixed_sum;

    assign bell_extended = {{2{bell_sample[23]}}, bell_sample};
    assign kick_extended = {{2{kick_sample[23]}}, kick_sample};
    assign clap_extended = {{2{clap_sample[23]}}, clap_sample};
    assign hihat_extended = {{2{hihat_sample[23]}}, hihat_sample};

    // Combine the four audio signals.
    assign mixed_sum = bell_extended + kick_extended +
                       clap_extended + hihat_extended;

    // Reduce the amplitude to prevent overflow.
    assign mixed_sample = mixed_sum >>> 2;

endmodule
