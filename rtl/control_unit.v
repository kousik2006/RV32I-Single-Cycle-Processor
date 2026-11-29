module control_unit (
    input [6:0] opcode,
    input [2:0] funct3,
    input [6:0] funct7,
    input [31:0] instruction,
    output reg [2:0] ALUOp,
    output reg ALUSrcA,
    output reg ALUSrcB,
    output reg [1:0] ResultSrc,
    output reg reg_write,
    output reg mem_read,
    output reg mem_write,
    output reg branch,
    output reg jump,
    output reg jalr,
    output reg illegal,
    output reg ecall,
    output reg ebreak
);

    always @(*) begin
        ALUOp = 3'b000;
        ALUSrcA = 1'b1; // rs1
        ALUSrcB = 1'b1; // immediate
        ResultSrc = 2'b00;
        reg_write = 1'b0;
        mem_read = 1'b0;
        mem_write = 1'b0;
        branch = 1'b0;
        jump = 1'b0;
        jalr = 1'b0;
        illegal = 1'b0;
        ecall = 1'b0;
        ebreak = 1'b0;

        case (opcode)
            7'b0110011: begin // OP
                ALUOp = 3'b010;
                ALUSrcB = 1'b0;
                reg_write = 1'b1;
                illegal = (funct7 != 7'b0000000) &&
                          !((funct7 == 7'b0100000) &&
                            ((funct3 == 3'b000) || (funct3 == 3'b101)));
            end
            7'b0010011: begin // OP-IMM
                ALUOp = 3'b011;
                reg_write = 1'b1;
                case (funct3)
                    3'b001: illegal = funct7 != 7'b0000000;
                    3'b101: illegal = (funct7 != 7'b0000000) &&
                                      (funct7 != 7'b0100000);
                    default: ;
                endcase
            end
            7'b0000011: begin // LOAD
                reg_write = 1'b1;
                mem_read = 1'b1;
                ResultSrc = 2'b01;
                case (funct3)
                    3'b000, 3'b001, 3'b010, 3'b100, 3'b101: ;
                    default: illegal = 1'b1;
                endcase
            end
            7'b0100011: begin // STORE
                mem_write = 1'b1;
                illegal = funct3 > 3'b010;
            end
            7'b1100011: begin // BRANCH
                ALUSrcA = 1'b0;
                branch = 1'b1;
                illegal = (funct3 == 3'b010) || (funct3 == 3'b011);
            end
            7'b1101111: begin // JAL
                ALUSrcA = 1'b0;
                jump = 1'b1;
                reg_write = 1'b1;
                ResultSrc = 2'b10;
            end
            7'b1100111: begin // JALR
                jump = 1'b1;
                jalr = 1'b1;
                reg_write = 1'b1;
                ResultSrc = 2'b10;
                illegal = funct3 != 3'b000;
            end
            7'b0110111: begin // LUI
                ALUOp = 3'b100;
                reg_write = 1'b1;
            end
            7'b0010111: begin // AUIPC
                ALUSrcA = 1'b0;
                reg_write = 1'b1;
            end
            7'b0001111: illegal = funct3 != 3'b000; // FENCE
            7'b1110011: begin
                case (instruction)
                    32'h00000073: ecall = 1'b1;
                    32'h00100073: ebreak = 1'b1;
                    default: illegal = 1'b1;
                endcase
            end
            default: illegal = 1'b1;
        endcase
    end

endmodule
