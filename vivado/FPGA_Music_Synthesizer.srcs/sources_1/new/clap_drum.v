`timescale 1ns / 1ps

module clap_drum
    (
        input wire sys_clk,
        input wire sys_rst_n,
        input wire sample_en,
        input wire clap_trigger,

        output wire signed [23:0] sample_out
    );

    reg [22:0] lfsr;
    reg [15:0] sample_count;
    reg [23:0] amplitude;
    reg clap_active;

    wire noise_bit;
    wire burst_active;
    wire signed [23:0] noise_sample;

    assign noise_bit = lfsr[22] ^ lfsr[17];

    // Generate three noise bursts followed by a decay tail.
    assign burst_active =
                        (sample_count < 16'd120) ||
                        ((sample_count >= 16'd240) &&
                         (sample_count < 16'd360)) ||
                        (sample_count >= 16'd480);

    assign noise_sample = lfsr[0] ?
                          $signed({1'b0, amplitude}) :
                          -$signed({1'b0, amplitude});

    assign sample_out = (clap_active && burst_active) ?
                        noise_sample : 24'sd0;

    // Generate noise and control the clap duration.
    always @(posedge sys_clk)
        begin
            if (!sys_rst_n)
                begin
                    lfsr <= 23'h5A3C1F;
                    sample_count <= 16'd0;
                    amplitude <= 24'd0;
                    clap_active <= 1'b0;
                end

            else if (clap_trigger)
                begin
                    lfsr <= 23'h5A3C1F;
                    sample_count <= 16'd0;
                    amplitude <= 24'd1800000;
                    clap_active <= 1'b1;
                end

            else if (sample_en && clap_active)
                begin
                    lfsr <= {lfsr[21:0], noise_bit};
                    sample_count <= sample_count + 1'b1;

                    if (sample_count >= 16'd650)
                        amplitude <= amplitude - (amplitude >> 6);

                    if (sample_count >= 16'd5000)
                        begin
                            amplitude <= 24'd0;
                            clap_active <= 1'b0;
                        end
                end
        end

endmodule
