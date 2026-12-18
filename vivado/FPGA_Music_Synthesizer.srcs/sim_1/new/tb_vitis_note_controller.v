`timescale 1ns / 1ps

module tb_vitis_note_controller;

    reg sys_clk;
    reg sys_rst_n;
    reg auto_note_trigger;
    reg [15:0] auto_note_freq;
    reg [15:0] vitis_note_freq;
    reg [1:0] vitis_control;

    wire note_trigger;
    wire [15:0] note_freq;
    wire vitis_ack;

    integer trigger_count;

    vitis_note_controller uut
        (
            .sys_clk(sys_clk),
            .sys_rst_n(sys_rst_n),
            .auto_note_trigger(auto_note_trigger),
            .auto_note_freq(auto_note_freq),
            .vitis_note_freq(vitis_note_freq),
            .vitis_control(vitis_control),

            .note_trigger(note_trigger),
            .note_freq(note_freq),
            .vitis_ack(vitis_ack)
        );

    // Audio clock: approximately 12.288 MHz.
    initial
        begin
            sys_clk = 1'b0;
            forever #40.69 sys_clk = ~sys_clk;
        end

    always @(posedge sys_clk)
        begin
            if (note_trigger)
                trigger_count = trigger_count + 1;
        end

    initial
        begin
            sys_rst_n = 1'b0;
            auto_note_trigger = 1'b0;
            auto_note_freq = 16'd392;
            vitis_note_freq = 16'd440;
            vitis_control = 2'b00;
            trigger_count = 0;

            #200;
            sys_rst_n = 1'b1;

            // Enable Vitis mode.
            #500;
            vitis_control = 2'b01;

            // Request first note: 440 Hz.
            #500;
            vitis_note_freq = 16'd440;

            #500;
            vitis_control = 2'b11;

            wait (vitis_ack == 1'b1);
            #200;

            if (note_freq !== 16'd440 || trigger_count != 1)
                $display("FAIL: First note");
            else
                $display("PASS: First note");

            // Request second note: 523 Hz.
            vitis_note_freq = 16'd523;

            #500;
            vitis_control = 2'b01;

            wait (vitis_ack == 1'b0);
            #200;

            if (note_freq !== 16'd523 || trigger_count != 2)
                $display("FAIL: Second note");
            else
                $display("PASS: Second note");

            // Request third note: 659 Hz.
            vitis_note_freq = 16'd659;

            #500;
            vitis_control = 2'b11;

            wait (vitis_ack == 1'b1);
            #200;

            if (note_freq !== 16'd659 || trigger_count != 3)
                $display("FAIL: Third note");
            else
                $display("PASS: Third note");

            $display("Handshake simulation complete.");
            
            $finish;
        end

endmodule
