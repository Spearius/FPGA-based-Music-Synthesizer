`timescale 1ns / 1ps

module ack_synchronizer
    (
        input wire axi_clk,
        input wire axi_rst_n,
        input wire ack_async,

        output wire ack_sync
    );

    (* ASYNC_REG = "TRUE" *) reg ack_meta;
    (* ASYNC_REG = "TRUE" *) reg ack_reg;

    always @(posedge axi_clk)
        begin
            if (!axi_rst_n)
                begin
                    ack_meta <= 1'b0;
                    ack_reg <= 1'b0;
                end

            else
                begin
                    ack_meta <= ack_async;
                    ack_reg <= ack_meta;
                end
        end

    assign ack_sync = ack_reg;

endmodule
