`timescale 1ns/1ps

module rv32i_core_tb;
    reg clk = 1'b0;
    reg rst = 1'b1;
    wire [31:0] pc;
    wire halted;
    wire [3:0] trap_cause;

    rv32i_core #(.IMEM_FILE("programs/demo.hex")) dut (
        .clk(clk), .rst(rst), .pc(pc), .halted(halted), .trap_cause(trap_cause)
    );

    always #5 clk = ~clk;

    task reset_core;
        begin
            rst = 1'b1;
            repeat (2) @(negedge clk);
            if (pc !== 32'b0 || halted !== 1'b0)
                $fatal(1, "Reset failed");
            rst = 1'b0;
        end
    endtask

    task check_halt;
        input [31:0] expected_pc;
        input [3:0] expected_cause;
        integer cycles;
        begin
            cycles = 0;
            while ((halted !== 1'b1) && cycles < 80) begin
                @(negedge clk);
                cycles = cycles + 1;
            end
            if (halted !== 1'b1 || pc !== expected_pc || trap_cause !== expected_cause)
                $fatal(1, "Expected halt at %h (cause %0d), got pc=%h cause=%0d halted=%b",
                       expected_pc, expected_cause, pc, trap_cause, halted);
            @(negedge clk);
            if (pc !== expected_pc || trap_cause !== expected_cause)
                $fatal(1, "Halt state changed without reset");
        end
    endtask

    task check_reg;
        input [4:0] number;
        input [31:0] expected;
        begin
            if (dut.rf.registers[number] !== expected)
                $fatal(1, "x%0d: expected %h, got %h", number, expected, dut.rf.registers[number]);
        end
    endtask

    initial begin
        $dumpfile("waves/rv32i_core.vcd");
        $dumpvars(0, rv32i_core_tb);

        reset_core;
        check_halt(32'h0d0, 4'd3);
        check_reg(1, 32'hffffffff);
        check_reg(2, 32'd1024);
        check_reg(3, 32'd1);
        check_reg(4, 32'h80000000);
        check_reg(5, 32'h12345000);
        check_reg(6, 32'h1018);
        check_reg(7, 32'd1025);
        check_reg(8, 32'd1023);
        check_reg(9, 32'd2);
        check_reg(10, 32'd1);
        check_reg(11, 32'd0);
        check_reg(12, 32'hfffffffe);
        check_reg(13, 32'h40000000);
        check_reg(14, 32'hc0000000);
        check_reg(15, 32'd1025);
        check_reg(16, 32'd0);
        check_reg(17, 32'd1);
        check_reg(18, 32'd0);
        check_reg(19, 32'hfffffbff);
        check_reg(20, 32'd1027);
        check_reg(21, 32'hff);
        check_reg(22, 32'h80000000);
        check_reg(23, 32'd1);
        check_reg(24, 32'hffffffff);
        check_reg(25, 32'hffffffff);
        check_reg(26, 32'hff);
        check_reg(27, 32'hffffffff);
        check_reg(28, 32'hffff);
        check_reg(29, 32'hffffff00);
        check_reg(30, 32'h0d8);
        check_reg(31, 32'h0cc);
        if ({dut.dmem.mem[7], dut.dmem.mem[6], dut.dmem.mem[5], dut.dmem.mem[4]} !== 32'h12345000)
            $fatal(1, "Subword stores changed the neighboring word");

        dut.imem.mem[0] = 32'h002001ef; // jal x3, +2
        reset_core;
        check_halt(32'd0, 4'd0);
        check_reg(3, 32'd1);

        dut.imem.mem[0] = 32'h400001ef; // jal x3, +1024
        reset_core;
        check_halt(32'h400, 4'd1);
        check_reg(3, 32'd4);

        dut.imem.mem[0] = 32'h022081b3; // mul x3, x1, x2 (outside RV32I)
        reset_core;
        check_halt(32'd0, 4'd2);
        check_reg(3, 32'd4);

        dut.imem.mem[0] = 32'h00102183; // lw x3, 1(x0)
        reset_core;
        check_halt(32'd0, 4'd4);
        check_reg(3, 32'd4);

        dut.imem.mem[0] = 32'h00001437; // lui x8, 1
        dut.imem.mem[1] = 32'h00040183; // lb x3, 0(x8)
        reset_core;
        check_halt(32'd4, 4'd5);
        check_reg(3, 32'd4);

        dut.imem.mem[0] = 32'h003010a3; // sh x3, 1(x0)
        reset_core;
        check_halt(32'd0, 4'd6);
        if (dut.dmem.mem[1] !== 8'hff || dut.dmem.mem[2] !== 8'hff)
            $fatal(1, "Misaligned store changed RAM");

        dut.imem.mem[0] = 32'h00001437; // lui x8, 1
        dut.imem.mem[1] = 32'h00340023; // sb x3, 0(x8)
        reset_core;
        check_halt(32'd4, 4'd7);
        if (dut.dmem.mem[0] !== 8'h00)
            $fatal(1, "Out-of-range store aliased to address zero");

        dut.imem.mem[0] = 32'h00300023; // sb x3, 0(x0)
        dut.imem.mem[1] = 32'h00000073; // ecall
        reset_core;
        if (dut.dmem.mem[0] !== 8'h00)
            $fatal(1, "Store committed during reset");
        check_halt(32'd4, 4'd11);
        if (dut.dmem.mem[0] !== 8'h04)
            $fatal(1, "Expected the store after reset");

        $display("RV32I core test passed");
        $finish;
    end
endmodule
