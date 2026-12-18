`timescale 1ns / 1ps

module tb_audio_mixer;

    reg sys_clk;
    reg sys_rst_n;
    reg sample_en;

    wire note_trigger;
    wire [15:0] note_freq;
    wire kick_trigger;
    wire clap_trigger;
    wire hihat_trigger;

    wire signed [23:0] bell_sample;
    wire signed [23:0] kick_sample;
    wire signed [23:0] clap_sample;
    wire signed [23:0] hihat_sample;
    wire signed [23:0] mixed_sample;

    reg [3:0] sample_counter;

    // Generate a 100 MHz simulation clock.
    initial
        begin
            sys_clk = 1'b0;
            forever #5 sys_clk = ~sys_clk;
        end

    // Initialize and release reset.
    initial
        begin
            sys_rst_n = 1'b0;
            #100;
            sys_rst_n = 1'b1;
        end

    // Generate sample enable every 10 clock cycles.
    always @(posedge sys_clk)
        begin
            if (!sys_rst_n)
                begin
                    sample_counter <= 4'd0;
                    sample_en <= 1'b0;
                end

            else if (sample_counter == 4'd9)
                begin
                    sample_counter <= 4'd0;
                    sample_en <= 1'b1;
                end

            else
                begin
                    sample_counter <= sample_counter + 1'b1;
                    sample_en <= 1'b0;
                end
        end

    song_sequencer sequencer_inst
        (
            .sys_clk(sys_clk),
            .sys_rst_n(sys_rst_n),
            .sample_en(sample_en),

            .note_trigger(note_trigger),
            .note_freq(note_freq),
            .kick_trigger(kick_trigger),
            .clap_trigger(clap_trigger),
            .hihat_trigger(hihat_trigger)
        );

    bell_synthesizer bell_inst
        (
            .sys_clk(sys_clk),
            .sys_rst_n(sys_rst_n),
            .sample_en(sample_en),
            .note_trigger(note_trigger),
            .note_freq(note_freq),

            .sample_out(bell_sample)
        );

    kick_drum kick_inst
        (
            .sys_clk(sys_clk),
            .sys_rst_n(sys_rst_n),
            .sample_en(sample_en),
            .kick_trigger(kick_trigger),

            .sample_out(kick_sample)
        );

    clap_drum clap_inst
        (
            .sys_clk(sys_clk),
            .sys_rst_n(sys_rst_n),
            .sample_en(sample_en),
            .clap_trigger(clap_trigger),

            .sample_out(clap_sample)
        );

    hihat_drum hihat_inst
        (
            .sys_clk(sys_clk),
            .sys_rst_n(sys_rst_n),
            .sample_en(sample_en),
            .hihat_trigger(hihat_trigger),

            .sample_out(hihat_sample)
        );

    audio_mixer mixer_inst
        (
            .bell_sample(bell_sample),
            .kick_sample(kick_sample),
            .clap_sample(clap_sample),
            .hihat_sample(hihat_sample),

            .mixed_sample(mixed_sample)
        );

    initial
        begin
            #1500000;
            
            $display("Audio mixer simulation completed.");
            
            $finish;
        end

endmodule
