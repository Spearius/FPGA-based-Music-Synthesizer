`timescale 1ns / 1ps

module axis_audio_formatter
    (
        input  wire        aclk,
        input  wire        aresetn,

        // AXI DMA input
        input  wire [31:0] s_axis_tdata,
        input  wire        s_axis_tvalid,
        output wire        s_axis_tready,

        // I2S transmitter output
        output wire [31:0] m_axis_tdata,
        output wire [2:0]  m_axis_tid,
        output wire        m_axis_tvalid,
        input  wire        m_axis_tready
    );

    // 0 = Left channel
    // 1 = Right channel
    reg channel_select;

    // Pass audio data to the I2S transmitter
    assign m_axis_tdata  = s_axis_tdata;
    assign m_axis_tvalid = s_axis_tvalid;
    assign s_axis_tready = m_axis_tready;

    // Generate the correct channel ID
    assign m_axis_tid = {2'b00, channel_select};

    // Alternate channels after a successful transfer
    always @(posedge aclk)
        begin
            if (!aresetn)
                begin
                    channel_select <= 1'b0;
                end
            else if (s_axis_tvalid && s_axis_tready)
                begin
                    channel_select <= ~channel_select;
                end
        end

endmodule
