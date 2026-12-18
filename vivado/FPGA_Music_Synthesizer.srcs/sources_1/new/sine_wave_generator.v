`timescale 1ns / 1ps

module sine_wave_generator
    (
        input wire sys_clk,
        input wire sys_rst_n,
        input wire sample_en,

        output reg signed [23:0] sample_out
    );

    localparam [31:0] PHASE_STEP = 32'd39370534;

    reg [31:0] phase_acc;
    reg signed [23:0] sine_value;

    wire [3:0] rom_addr;

    assign rom_addr = phase_acc[31:28];

    // Store one complete sine-wave cycle using 16 values.
    always @(*)
    begin
        case (rom_addr)
            4'd0:  sine_value = 24'sd0;
            4'd1:  sine_value = 24'sd1530734;
            4'd2:  sine_value = 24'sd2828427;
            4'd3:  sine_value = 24'sd3695518;
            4'd4:  sine_value = 24'sd4000000;
            4'd5:  sine_value = 24'sd3695518;
            4'd6:  sine_value = 24'sd2828427;
            4'd7:  sine_value = 24'sd1530734;
            4'd8:  sine_value = 24'sd0;
            4'd9:  sine_value = -24'sd1530734;
            4'd10: sine_value = -24'sd2828427;
            4'd11: sine_value = -24'sd3695518;
            4'd12: sine_value = -24'sd4000000;
            4'd13: sine_value = -24'sd3695518;
            4'd14: sine_value = -24'sd2828427;
            4'd15: sine_value = -24'sd1530734;

            default: sine_value = 24'sd0;
        endcase
    end

    // Advance the waveform whenever a new sample is requested.
    always @(posedge sys_clk)
    begin
        if (!sys_rst_n)
        begin
            phase_acc <= 32'd0;
            sample_out <= 24'sd0;
        end

        else if (sample_en)
        begin
            phase_acc <= phase_acc + PHASE_STEP;
            sample_out <= sine_value;
        end
    end

endmodule
