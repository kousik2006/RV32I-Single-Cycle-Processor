module rv32i_core #(
    parameter IMEM_FILE = ""
) (
    input clk,
    input rst,
    output [31:0] pc,
    output reg halted,
    output reg [3:0] trap_cause
);

    wire [31:0] instruction, immediate, pc_plus_4, pc_next;
    wire [31:0] rs1_data, rs2_data, alu_a, alu_b, alu_result;
    wire [31:0] memory_data, write_data;
    wire [6:0] opcode, funct7;
    wire [4:0] rs1, rs2, rd;
    wire [2:0] funct3, ImmSrc, ALUOp;
    wire [3:0] ALUControl;
    wire [1:0] ResultSrc;
    wire ALUSrcA, ALUSrcB, reg_write, mem_read, mem_write;
    wire branch, branch_taken, jump, jalr, illegal, ecall, ebreak;
    wire fetch_valid, target_misaligned, data_misaligned, data_out_of_range;
    wire commit;

    reg trap;
    reg [3:0] cause;

    assign commit = !rst && !halted && !trap;

    pc counter (
        .clk(clk), .rst(rst), .pc_next(commit ? pc_next : pc), .pc(pc)
    );

    instruction_memory #(.INIT_FILE(IMEM_FILE)) imem (
        .address(pc), .instruction(instruction), .valid(fetch_valid)
    );

    instruction_decoder decoder (
        .instruction(instruction), .opcode(opcode), .rs1(rs1), .rs2(rs2),
        .rd(rd), .funct3(funct3), .funct7(funct7), .ImmSrc(ImmSrc)
    );

    immediate_generator imm_gen (
        .instruction(instruction), .ImmSrc(ImmSrc), .immediate(immediate)
    );

    control_unit control (
        .opcode(opcode), .funct3(funct3), .funct7(funct7),
        .instruction(instruction), .ALUOp(ALUOp), .ALUSrcA(ALUSrcA),
        .ALUSrcB(ALUSrcB), .ResultSrc(ResultSrc), .reg_write(reg_write),
        .mem_read(mem_read), .mem_write(mem_write), .branch(branch),
        .jump(jump), .jalr(jalr), .illegal(illegal), .ecall(ecall),
        .ebreak(ebreak)
    );

    register_file rf (
        .clk(clk), .rs1(rs1), .rs2(rs2), .rd(rd),
        .reg_write(commit && reg_write), .write_data(write_data),
        .read_data1(rs1_data), .read_data2(rs2_data)
    );

    alu_src_mux_a src_a (
        .rs1(rs1_data), .pc(pc), .ALUSrcA(ALUSrcA), .alu_a(alu_a)
    );

    alu_src_mux_b src_b (
        .rs2(rs2_data), .immediate(immediate), .ALUSrcB(ALUSrcB), .alu_b(alu_b)
    );

    alu_control alu_decode (
        .funct3(funct3), .funct7(funct7), .ALUOp(ALUOp), .ALUControl(ALUControl)
    );

    alu execute (
        .a(alu_a), .b(alu_b), .alu_control(ALUControl), .result(alu_result), .zero()
    );

    branch_compare compare (
        .rs1_data(rs1_data), .rs2_data(rs2_data), .funct3(funct3), .taken(branch_taken)
    );

    next_pc pc_select (
        .pc(pc), .alu_result(alu_result), .redirect(jump || (branch && branch_taken)),
        .jalr(jalr), .pc_plus_4(pc_plus_4), .pc_next(pc_next), .misaligned(target_misaligned)
    );

    data_memory dmem (
        .clk(clk), .mem_read(mem_read), .mem_write(commit && mem_write),
        .funct3(funct3), .address(alu_result), .write_data(rs2_data),
        .read_data(memory_data), .misaligned(data_misaligned), .out_of_range(data_out_of_range)
    );

    writeback_mux writeback (
        .alu_result(alu_result), .memory_data(memory_data), .pc_plus_4(pc_plus_4),
        .ResultSrc(ResultSrc), .write_data(write_data)
    );

    always @(*) begin
        trap = 1'b1;
        cause = 4'd0;
        if (!fetch_valid)
            cause = 4'd1;
        else if (illegal)
            cause = 4'd2;
        else if (ebreak)
            cause = 4'd3;
        else if (ecall)
            cause = 4'd11;
        else if (target_misaligned)
            cause = 4'd0;
        else if ((mem_read || mem_write) && data_misaligned)
            cause = mem_write ? 4'd6 : 4'd4;
        else if ((mem_read || mem_write) && data_out_of_range)
            cause = mem_write ? 4'd7 : 4'd5;
        else
            trap = 1'b0;
    end

    always @(posedge clk) begin
        if (rst) begin
            halted <= 1'b0;
            trap_cause <= 4'd0;
        end else if (!halted && trap) begin
            halted <= 1'b1;
            trap_cause <= cause;
        end
    end

endmodule
