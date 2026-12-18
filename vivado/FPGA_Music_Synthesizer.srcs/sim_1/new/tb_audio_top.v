`timescale 1ns / 1ps

module tb_audio;

    reg audio_mclk;
    reg sys_rst_n;

    wire audio_sclk;
    wire audio_lrclk;
    wire audio_sdata;
    wire sample_en;
    wire [5:0] bit_index;
    wire [1:0] mclk_index;
    wire signed [23:0] sample_data;

    // Generate the 12.288 MHz audio master clock.
    initial
        begin
            audio_mclk = 1'b0;
            forever #40.690104 audio_mclk = ~audio_mclk;
        end

    // Apply reset and run the audio simulation.
    initial
        begin
            sys_rst_n = 1'b0;

            #500;
            sys_rst_n = 1'b1;

            #5000000;
            
            $finish;
        end

    // Generate the serial clock and left/right channel timing.
    audio_clock_controller audio_clock_inst
        (
            .audio_mclk(audio_mclk),
            .sys_rst_n(sys_rst_n),

            .audio_sclk(audio_sclk),
            .audio_lrclk(audio_lrclk),
            .sample_en(sample_en),
            .bit_index(bit_index),
            .mclk_index(mclk_index)
        );

    // Generate the 440 Hz sine-wave samples.
    sine_wave_generator sine_wave_inst
        (
            .sys_clk(audio_mclk),
            .sys_rst_n(sys_rst_n),
            .sample_en(sample_en),

            .sample_out(sample_data)
        );

    // Transmit the audio samples using the I2S interface.
    i2s_transmitter i2s_inst
        (
            .audio_mclk(audio_mclk),
            .sys_rst_n(sys_rst_n),
            .bit_count(bit_index),
            .mclk_count(mclk_index),
            .sample_in(sample_data),

            .audio_sdata(audio_sdata)
        );

endmodule
