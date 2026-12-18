`timescale 1ns / 1ps

module hihat_drum
    (
        input wire sys_clk,
        input wire sys_rst_n,
        input wire sample_en,
        input wire hihat_trigger,

        output wire signed [23:0] sample_out
    );

    reg [22:0] lfsr;
    reg [15:0] sample_count;
    reg [23:0] amplitude;
    reg previous_noise;
    reg hihat_active;

    wire noise_bit;
    wire signed [23:0] noise_sample;

    assign noise_bit = lfsr[22] ^ lfsr[17];

    // Emphasize rapid changes in the noise signal.
    assign noise_sample = (lfsr[0] && !previous_noise) ?
                          $signed({1'b0, amplitude}) :
                          (!lfsr[0] && previous_noise) ?
                          -$signed({1'b0, amplitude}) :
                          24'sd0;

    assign sample_out = hihat_active ?
                        noise_sample : 24'sd0;

    // Generate a short burst of high-frequency noise.
    always @(posedge sys_clk)
        begin
            if (!sys_rst_n)
                begin
                    lfsr <= 23'h6D2B79;
                    sample_count <= 16'd0;
                    amplitude <= 24'd0;
                    previous_noise <= 1'b0;
                    hihat_active <= 1'b0;
                end

            else if (hihat_trigger)
                begin
                    lfsr <= 23'h6D2B79;
                    sample_count <= 16'd0;
                    amplitude <= 24'd1200000;
                    previous_noise <= 1'b0;
                    hihat_active <= 1'b1;
                end

            else if (sample_en && hihat_active)
                begin
                    lfsr <= {lfsr[21:0], noise_bit};
                    previous_noise <= lfsr[0];
                    sample_count <= sample_count + 1'b1;

                    if (sample_count[4:0] == 5'd31)
                        amplitude <= amplitude - (amplitude >> 5);

                    if (sample_count >= 16'd2400)
                        begin
                            amplitude <= 24'd0;
                            hihat_active <= 1'b0;
                        end
                end
        end

endmodule
