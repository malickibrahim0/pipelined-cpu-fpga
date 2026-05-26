module Program_Counter_Pipelined(
input  logic clk, reset,
// Signals from the Execute Stage (IF_EX struct)
input  logic [3:0] OPCODE_EX,
input  logic [7:0] IF_EX_PC,     // The PC of the instruction evaluating the jump
input  logic [7:0] Alu_out,      // The target address for JMP
input  logic [7:0] A, B,         // Register values to evaluate CMPJ
input  logic [3:0] RD,           // The offset for CMPJ
output logic [7:0] PC,           // Current fetch address sent to ROM
output logic branch_taken        // Flag sent to top-level to trigger a flush
);

logic [7:0] PC_reg, next_PC;

localparam JMP  = 4'hE;
localparam CMPJ = 4'hD;
localparam HLT = 4'hF;


always_comb begin
    // Default: Increment the fetch counter by 1
    next_PC = PC_reg + 8'h01;
    branch_taken = 1'b0;

    // Override if a jump is executing
    case (OPCODE_EX)
        JMP: begin
            next_PC = Alu_out;
            branch_taken = 1'b1;
        end
        CMPJ: begin
            if (A >= B) begin
                // CMPJ jumps relative to the instruction's own PC
                next_PC = IF_EX_PC + {4'b0, RD}; 
                branch_taken = 1'b1;
            end
        end
        HLT: begin
            next_PC = PC_reg;       // Freeze the PC in place
            branch_taken = 1'b1;    // Constantly flush the invalid instructions behind it
        end
        default: begin
            next_PC = PC_reg + 8'h01;
            branch_taken = 1'b0;
        end
    endcase
end

// Clock the PC
always_ff @(posedge clk or posedge reset) begin
    if (reset)
        PC_reg <= 8'h00;
    else
        PC_reg <= next_PC;
end

// Route the internal register to the output port
assign PC = PC_reg;

endmodule

module Program_Counter_Pipelined_tb();
logic clk, reset;
logic [3:0] OPCODE_EX;
logic [7:0] IF_EX_PC, Alu_out, A, B;
logic [3:0] RD;
logic [7:0] PC;
logic branch_taken;

localparam JMP  = 4'hE;
localparam CMPJ = 4'hD;
localparam HLT = 4'hF;
localparam NOP = 4'h0;  // Default case for testing

Program_Counter_Pipelined TEST (.clk(clk), .reset(reset), .OPCODE_EX(OPCODE_EX), .IF_EX_PC(IF_EX_PC), 
                                .Alu_out(Alu_out), .A(A), .B(B), .RD(RD), .PC(PC), .branch_taken(branch_taken));

// Clock generation (Period = 20)
initial begin
    clk = 1'b0;
    forever #10 clk = ~clk;
end

// Reset generation
initial begin
    reset = 1'b1;
    #20 reset = 1'b0;
end

always @(negedge clk) begin
    $display("Time: %0t | PC: %02h, IF_EX_PC: %02h, Alu_out: %02h, A: %02h, B: %02h, RD: %01h, branch_taken: %01h", 
             $time, PC, IF_EX_PC, Alu_out, A, B, RD, branch_taken);
end

initial begin
    // Initialization
    OPCODE_EX = NOP; 
    IF_EX_PC = 8'h00; 
    Alu_out = 8'h00; 
    A = 8'h00; 
    B = 8'h00; 
    RD = 4'h0;
    #25;

    // Test Case 1 - NOP (No Operation)
    // PC should count normally (No jumps)
    OPCODE_EX = NOP;
    #20;


    // Test Case 2 - JMP
    // PC should jump to Alu_out and branch_taken should be high
    OPCODE_EX = JMP;
    IF_EX_PC = 8'hA0;
    Alu_out = 8'hB0;
    #20;


    // Test Case 3 - CMPJ (Condtion False)
    // A < B, so branch_taken should be low
    // PC should count normally
    OPCODE_EX = CMPJ;
    IF_EX_PC = 8'hA0;
    A = 8'hC0;
    B = 8'hD0;
    RD = 4'hE;
    #20;

    // Test Case 4 - CMPJ (Condition True)
    // A >= B, so branch_taken should be high
    // PC should jump to IF_EX_PC + RD (0xA0 + 0xE = 0xAE)
    OPCODE_EX = CMPJ;
    IF_EX_PC = 8'hA0;
    A = 8'hD0;
    B = 8'hC0;
    RD = 4'hE;
    #20;

    // Test Case 5 - HLT
    // PC Should freeze and branch_taken should be high
    OPCODE_EX = HLT;
    #40; 

    $stop;

end

endmodule