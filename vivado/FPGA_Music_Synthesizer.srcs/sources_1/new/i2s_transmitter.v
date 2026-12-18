
`timescale 1ns / 1ps

module i2s_transmitter
    (
        input wire audio_mclk,
        input wire sys_rst_n,
        input wire [5:0] bit_count,
        input wire [1:0] mclk_count,
        input wire signed [23:0] sample_in,

        output reg audio_sdata
    );

    reg [23:0] sample_reg;

    // Capture the next sample and update data on falling SCLK edges.
    always @(posedge audio_mclk)
        begin
            if (!sys_rst_n)
                begin
                    sample_reg <= 24'd0;
                    audio_sdata <= 1'b0;
                end

            else if (mclk_count == 2'd3)
                begin
                    // Capture a new sample at the stereo-frame boundary.
                    if (bit_count == 6'd63)
                        sample_reg <= sample_in;

                    // Send the left-channel audio bits.
                    if (bit_count >= 6'd0 && bit_count <= 6'd23)
                        audio_sdata <= sample_reg[23 - bit_count];

                    // Send the right-channel audio bits.
                    else if (bit_count >= 6'd32 && bit_count <= 6'd55)
                        audio_sdata <= sample_reg[55 - bit_count];

                    // Send zeros during the remaining slot bits.
                    else
                        audio_sdata <= 1'b0;
                end
        end

endmodule
