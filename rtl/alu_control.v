module alu_control (
    input      [2:0] funct3,
    input      [6:0] funct7,   
    input      [2:0] ALUOp,
    output reg [3:0] ALUControl
);

    always @(*) begin
        case (ALUOp)
            3'b000: ALUControl = 4'b0000; // Address and target addition

            3'b001: ALUControl = 4'b0001; // SUB

            3'b100: ALUControl = 4'b1010; // Pass the LUI immediate

            // For ADDI, instruction[30] is part of the immediate.
            3'b010,
            3'b011: case (funct3)
                3'b000: ALUControl = ((ALUOp == 3'b010) && funct7[5]) ? 4'b0001 : 4'b0000;
                3'b001: ALUControl = 4'b0111;                     // SLL  / SLLI
                3'b010: ALUControl = 4'b0101;                     // SLT  / SLTI
                3'b011: ALUControl = 4'b0110;                     // SLTU / SLTIU
                3'b100: ALUControl = 4'b0100;                     // XOR  / XORI
                3'b101: ALUControl = funct7[5] ? 4'b1001 : 4'b1000; // SRA  / SRL
                3'b110: ALUControl = 4'b0011;                     // OR   / ORI
                3'b111: ALUControl = 4'b0010;                     // AND  / ANDI
                default: ALUControl = 4'b0000;
            endcase

            default: ALUControl = 4'b0000;
        endcase
    end

endmodule