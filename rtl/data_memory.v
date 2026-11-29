module data_memory (
    input clk,
    input mem_read,
    input mem_write,
    input [2:0] funct3,
    input [31:0] address,
    input [31:0] write_data,
    output reg [31:0] read_data,
    output misaligned,
    output out_of_range
);

    reg [7:0] mem [0:4095];

    wire [11:0] byte0 = address[11:0];
    wire [11:0] byte1 = byte0 + 12'd1;
    wire [11:0] byte2 = byte0 + 12'd2;
    wire [11:0] byte3 = byte0 + 12'd3;

    wire [7:0] b0 = mem[byte0];
    wire [7:0] b1 = mem[byte1];
    wire [7:0] b2 = mem[byte2];
    wire [7:0] b3 = mem[byte3];

    // An aligned byte, halfword or word fits if its first byte is in RAM.
    assign out_of_range = address[31:12] != 20'b0;
    assign misaligned = ((funct3[1:0] == 2'b01) && address[0]) ||
                        ((funct3[1:0] == 2'b10) && (address[1:0] != 2'b00));

    always @(*) begin
        read_data = 32'b0;
        if (mem_read && !misaligned && !out_of_range) begin
            case (funct3)
                3'b000: read_data = {{24{b0[7]}}, b0};     // LB
                3'b001: read_data = {{16{b1[7]}}, b1, b0}; // LH
                3'b010: read_data = {b3, b2, b1, b0};      // LW
                3'b100: read_data = {24'b0, b0};           // LBU
                3'b101: read_data = {16'b0, b1, b0};       // LHU
                default: ;
            endcase
        end
    end

    always @(posedge clk) begin
        if (mem_write && !misaligned && !out_of_range) begin
            case (funct3)
                3'b000: mem[byte0] <= write_data[7:0];
                3'b001: begin
                    mem[byte0] <= write_data[7:0];
                    mem[byte1] <= write_data[15:8];
                end
                3'b010: begin
                    mem[byte0] <= write_data[7:0];
                    mem[byte1] <= write_data[15:8];
                    mem[byte2] <= write_data[23:16];
                    mem[byte3] <= write_data[31:24];
                end
                default: ;
            endcase
        end
    end

endmodule
