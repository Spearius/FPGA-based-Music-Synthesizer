`timescale 1ns / 1ps

module vitis_drum_controller
    (
        input wire sys_clk,                // 12.288 MHz audio clock.
        input wire sys_rst_n,              // Active-low reset.
        input wire sample_en,              // Audio sample enable pulse.
        input wire [3:0] vitis_drum,       // Four-bit drum command from AXI GPIO.
        input wire auto_kick_trigger,      // Automatic kick trigger.
        input wire auto_clap_trigger,      // Automatic clap trigger.
        input wire auto_hihat_trigger,     // Automatic hi-hat trigger.

        output wire kick_trigger,          // Final kick trigger.
        output wire clap_trigger,          // Final clap trigger.
        output wire hihat_trigger          // Final hi-hat trigger.
    );

    // Synchronize the AXI GPIO signals into the audio clock domain.
    (* ASYNC_REG = "TRUE" *) reg [3:0] drum_meta;
    (* ASYNC_REG = "TRUE" *) reg [3:0] drum_sync;

    reg [2:0] drum_prev;                   // Previous drum command values.
    reg [2:0] drum_pending;                // Drum hits waiting for an audio sample.

    wire [2:0] new_hits;                   // Newly detected drum requests.
    wire drum_mode;                        // Selects automatic or Vitis control.

    // Bit 3 selects the operating mode.
    assign drum_mode = drum_sync[3];

    // Detect a rising edge on each drum command bit.
    assign new_hits = drum_sync[2:0] & ~drum_prev;

    always @(posedge sys_clk or negedge sys_rst_n)
        begin
            if (!sys_rst_n)
                begin
                    drum_meta <= 4'b0000;      // Clear first synchronizer stage.
                    drum_sync <= 4'b0000;      // Clear second synchronizer stage.
                    drum_prev <= 3'b000;      // Clear previous command values.
                    drum_pending <= 3'b000;   // Clear pending drum hits.
                end

            else
                begin
                    drum_meta <= vitis_drum;      // Capture incoming GPIO bits.
                    drum_sync <= drum_meta;       // Synchronize to audio clock.
                    drum_prev <= drum_sync[2:0];  // Save previous drum values.

                    if (!drum_mode)
                        begin
                            drum_pending <= 3'b000;  // Clear Vitis hits in automatic mode.
                        end

                    else
                        begin
                            // Save new hits until the next audio sample.
                            // Clear completed hits when sample_en is asserted.
                            drum_pending <= (sample_en ? 3'b000 : drum_pending) | new_hits;
                        end
                end
        end

    // In Vitis mode, generate a kick pulse at the next audio sample.
    // Otherwise, use the existing automatic kick trigger.
    assign kick_trigger = drum_mode ?
                          (sample_en && drum_pending[0]) :
                          auto_kick_trigger;

    // In Vitis mode, generate a clap pulse at the next audio sample.
    // Otherwise, use the existing automatic clap trigger.
    assign clap_trigger = drum_mode ?
                          (sample_en && drum_pending[1]) :
                          auto_clap_trigger;

    // In Vitis mode, generate a hi-hat pulse at the next audio sample.
    // Otherwise, use the existing automatic hi-hat trigger.
    assign hihat_trigger = drum_mode ?
                           (sample_en && drum_pending[2]) :
                           auto_hihat_trigger;

endmodule
