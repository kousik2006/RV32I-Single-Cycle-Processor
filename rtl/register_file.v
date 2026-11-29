module register_file(
    input [4:0] rs1,
    input [4:0] rs2,
    input clk,
    input reg_write,
    input [31:0] write_data,
    input [4:0] rd,
    output [31:0] read_data1,
    output [31:0] read_data2
);

    reg [31:0] registers [31:1];

    assign read_data1 = (rs1 == 5'd0) ? 32'b0 : registers[rs1];
    assign read_data2 = (rs2 == 5'd0) ? 32'b0 : registers[rs2];

    always @(posedge clk) begin
        if (reg_write && (rd != 5'd0))
            registers[rd] <= write_data;
    end

endmodule
