`timescale 1ns / 1ps

module tb_song_sequencer;

    reg sys_clk;
    reg sys_rst_n;
    reg sample_en;

    wire note_trigger;
    wire [15:0] note_freq;
    wire kick_trigger;
    wire clap_trigger;
    wire hihat_trigger;

    integer sample_counter;

    song_sequencer DUT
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

    // Accelerated sample enable for functional testing.
    initial
        begin
            sys_clk = 1'b0;
            forever #5 sys_clk = ~sys_clk;
        end

    initial
        begin
            sys_rst_n = 1'b0;
            sample_en = 1'b0;
            sample_counter = 0;

            #100;
            sys_rst_n = 1'b1;
        end

    // Generate one sample enable pulse every 10 clock cycles.
    always @(posedge sys_clk)
        begin
            if (!sys_rst_n)
                begin
                    sample_counter <= 0;
                    sample_en <= 1'b0;
                end

            else if (sample_counter == 9)
                begin
                    sample_counter <= 0;
                    sample_en <= 1'b1;
                end

            else
                begin
                    sample_counter <= sample_counter + 1;
                    sample_en <= 1'b0;
                end
        end

    // Display instrument triggers in the simulation console.
    always @(posedge sys_clk)
        begin
            if (sys_rst_n)
                begin
                    if (note_trigger)
                        $display("Time=%0t Bell note=%0d Hz", $time, note_freq);

                    if (kick_trigger)
                        $display("Time=%0t Kick", $time);

                    if (clap_trigger)
                        $display("Time=%0t Clap", $time);

                    if (hihat_trigger)
                        $display("Time=%0t Hi-Hat", $time);
                end
        end

    initial
        begin
            #65000000;
            
            $display("Simulation completed.");
            
            $finish;
        end

endmodule
