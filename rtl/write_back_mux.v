module writeback_mux(
    input [31:0] alu_result,
    input [31:0] memory_data,
    input [31:0] pc_plus_4,
    input [1:0] ResultSrc,
    output reg [31:0] write_data
);

    always @(*) begin
        case (ResultSrc)
            2'b00 : write_data = alu_result;
            2'b01 : write_data = memory_data;
            2'b10 : write_data = pc_plus_4;
            default : write_data = 32'd0;
        endcase
    end

endmodule
