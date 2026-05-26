// Same as FSM ROM but removed the internal memory array and replaced it with a case statement
// Did it for simplicity and to avoid the combinational loop that was caused by the internal memory array
// The ROM is purely combinational and just outputs the instruction based on the input PC
module ROM_Pipelined(
input  logic [7:0] PC, 
output logic [15:0] IR
);

localparam LDI  = 4'h1, ADD  = 4'h2, SUB  = 4'h3, ADI  = 4'h4,
           MUL  = 4'h5, DIV  = 4'h6, DEC  = 4'h7, INC  = 4'h8,
           NOR  = 4'h9, NAND = 4'hA, XOR  = 4'hB, COMP = 4'hC,
           CMPJ = 4'hD, JMP  = 4'hE, HLT  = 4'hF;

always_comb begin
    IR = 16'h0000;                                // Default instruction for PC > 20
    case (PC)
        8'd0:  IR = {LDI,  4'h0, 4'h0, 4'h0};     // 16'h1000
        8'd1:  IR = {LDI,  4'h0, 4'h1, 4'h1};     // 16'h1011
        8'd2:  IR = {LDI,  4'h0, 4'h0, 4'h2};     // 16'h1002
        8'd3:  IR = {LDI,  4'h0, 4'hA, 4'h3};     // 16'h10A3
        8'd4:  IR = {CMPJ, 4'h2, 4'h3, 4'h6};     // 16'hD236
        8'd5:  IR = {ADD,  4'h0, 4'h1, 4'h4};     // 16'h2014
        8'd6:  IR = {ADI,  4'h1, 4'h0, 4'h0};     // 16'h4100
        8'd7:  IR = {ADI,  4'h4, 4'h0, 4'h1};     // 16'h4401
        8'd8:  IR = {INC,  4'h0, 4'h2, 4'h2};     // 16'h8022
        8'd9:  IR = {JMP,  4'h0, 4'h4, 4'h0};     // 16'hE040
        8'd10: IR = {ADI,  4'h4, 4'h0, 4'h5};     // 16'h4405
        8'd11: IR = {DIV,  4'h5, 4'h3, 4'h6};     // 16'h6536
        8'd12: IR = {MUL,  4'h6, 4'h3, 4'h7};     // 16'h5637
        8'd13: IR = {SUB,  4'h5, 4'h3, 4'h8};     // 16'h3538
        8'd14: IR = {ADI,  4'h3, 4'h2, 4'h9};     // 16'h4329
        8'd15: IR = {DEC,  4'h0, 4'h9, 4'hA};     // 16'h709A
        8'd16: IR = {DEC,  4'h0, 4'hA, 4'hB};     // 16'h70AB
        8'd17: IR = {XOR,  4'hB, 4'h8, 4'hC};     // 16'hBB8C
        8'd18: IR = {NOR,  4'hC, 4'h1, 4'hD};     // 16'h9C1D
        8'd19: IR = {COMP, 4'h0, 4'hD, 4'hF};     // 16'hC0DF
        8'd20: IR = {HLT,  4'h0, 4'h0, 4'h0};     // 16'hF000
        default: IR = 16'h0000;                   // Handles PC > 20
    endcase
end

endmodule

module ROM_Pipelined_tb();
logic [7:0] PC;
logic [15:0] IR;

ROM_Pipelined TEST (.PC(PC), .IR(IR));

task test_rom();
    begin
        // Test all valid addresses
        for (int i = 0; i <= 20; i++) begin
            PC = i;
            #5; // Wait for combinational logic to settle
            $display("PC: %d, IR: %h", PC, IR);
            if (IR == 16'h0000) begin
                $display("Found default instruction at PC: %d", PC);
            end
        end
        
        // Test an PC out of range address
        PC = 8'd255;
        #5;
        $display("PC: %d, IR: %h", PC, IR);
    end
endtask

initial begin
    test_rom();
end

endmodule