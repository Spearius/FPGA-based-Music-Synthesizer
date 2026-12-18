`timescale 1ns / 1ps

module audio_clock_controller
    (
        input wire audio_mclk,
        input wire sys_rst_n,

        output reg audio_sclk,
        output reg audio_lrclk,
        output reg sample_en,
        output wire [5:0] bit_index,
        output wire [1:0] mclk_index
    );

    reg [1:0] mclk_count;
    reg [5:0] bit_count;
    
    assign bit_index = bit_count;
    assign mclk_index = mclk_count;

    // Divide MCLK by four to generate the serial clock.
    always @(posedge audio_mclk)
        begin
            if (!sys_rst_n)
                begin
                    mclk_count <= 2'd0;
                    bit_count <= 6'd0;
                    audio_sclk <= 1'b0;
                    audio_lrclk <= 1'b0;
                    sample_en <= 1'b0;
                end
    
            else
                begin
                    sample_en <= 1'b0;
                    mclk_count <= mclk_count + 1'b1;
        
                    if (mclk_count == 2'd1)
                        audio_sclk <= 1'b1;
        
                    else if (mclk_count == 2'd3)
                        begin
                            audio_sclk <= 1'b0;
                            bit_count <= bit_count + 1'b1;
            
                            if (bit_count == 6'd31)
                                audio_lrclk <= 1'b1;
            
                            else if (bit_count == 6'd63)
                                begin
                                    audio_lrclk <= 1'b0;
                                    sample_en <= 1'b1;
                                end
                        end
                end
        end

endmodule
