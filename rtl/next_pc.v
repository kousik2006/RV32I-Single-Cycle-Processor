module next_pc (
    input [31:0] pc,
    input [31:0] alu_result,
    input redirect,
    input jalr,
    output [31:0] pc_plus_4,
    output [31:0] pc_next,
    output misaligned
);

    wire [31:0] target = {alu_result[31:1], alu_result[0] & !jalr};

    assign pc_plus_4 = pc + 32'd4;
    assign pc_next = redirect ? target : pc_plus_4;
    assign misaligned = redirect && (target[1:0] != 2'b00);

endmodule
