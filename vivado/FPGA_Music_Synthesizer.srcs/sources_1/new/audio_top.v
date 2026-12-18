`timescale 1ns / 1ps

module audio_top
    (
        input wire sys_clk,
        input wire reset_btn,

        output wire audio_mclk,
        output wire audio_sclk,
        output wire audio_lrclk,
        output wire audio_sdata,
        output wire ac_muten,
        output wire audio_IIC_scl_io,
        inout wire audio_IIC_sda_io
    );

    wire audio_clk;
    wire clk_locked;
    wire sample_en;
    wire codec_ready;
    wire codec_error;
    wire [5:0] bit_index;
    wire [1:0] mclk_index;
    wire signed [23:0] sample_data;
    wire sys_rst_n;
    wire audio_rst_n;

    assign sys_rst_n = ~reset_btn;
    assign audio_rst_n = sys_rst_n & clk_locked;
    assign audio_mclk = audio_clk;
    assign ac_muten = codec_ready & ~codec_error;

    // Generate the audio master clock.
    clk_wiz_0 clk_wiz_inst
        (
            .clk_in1(sys_clk),
            .reset(~sys_rst_n),

            .clk_out1(audio_clk),
            .locked(clk_locked)
        );

    // Generate the serial clock and left/right channel timing.
    audio_clock_controller audio_clock_inst
        (
            .audio_mclk(audio_clk),
            .sys_rst_n(audio_rst_n),

            .audio_sclk(audio_sclk),
            .audio_lrclk(audio_lrclk),
            .sample_en(sample_en),
            .bit_index(bit_index),
            .mclk_index(mclk_index)
        );

    // Generate the 440 Hz sine-wave samples.
    sine_wave_generator sine_wave_inst
        (
            .sys_clk(audio_clk),
            .sys_rst_n(audio_rst_n),
            .sample_en(sample_en),

            .sample_out(sample_data)
        );

    // Transmit the audio samples to the codec.
    i2s_transmitter i2s_inst
        (
            .audio_mclk(audio_clk),
            .sys_rst_n(audio_rst_n),
            .bit_count(bit_index),
            .mclk_count(mclk_index),
            .sample_in(sample_data),

            .audio_sdata(audio_sdata)
        );

    // Configure the SSM2603 codec through I2C.
    codec_i2c_controller #(.CLK_FREQ(125000000)) codec_i2c_inst
        (
            .sys_clk(sys_clk),
            .sys_rst_n(audio_rst_n),

            .i2c_scl(audio_IIC_scl_io),
            .i2c_sda(audio_IIC_sda_io),
            .codec_ready(codec_ready),
            .codec_error(codec_error)
        );

endmodule
