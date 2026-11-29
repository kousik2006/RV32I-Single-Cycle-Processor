module instruction_memory #(
    parameter INIT_FILE = ""
) (
    input [31:0] address,
    output [31:0] instruction,
    output valid
);

    reg [31:0] mem [0:255];
    integer i;

    initial begin
        for (i = 0; i < 256; i = i + 1)
            mem[i] = 32'b0;
        if (INIT_FILE != "")
            $readmemh(INIT_FILE, mem);
    end

    assign valid = (address[31:10] == 22'b0) && (address[1:0] == 2'b00);
    assign instruction = valid ? mem[address[9:2]] : 32'b0;

endmodule
