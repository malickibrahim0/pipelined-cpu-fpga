typedef struct packed {
logic [15:0] IR;
logic [7:0] PC;
logic [7:0] A, B;
logic [3:0] RA, RB, RD;
logic [3:0] OPCODE;
} IF_EX_t;

typedef struct packed {
logic [7:0] alu_out;
logic [3:0] RD;
logic [3:0] OPCODE;
} EX_WB_t;

module Lab5_Pipelined(
input  clk, reset, 
output logic [3:0] OPCODE_WB,
output logic [7:0] PC, Alu_out, RF_data_in, 
output logic Cout, OF 
); 

// Combinational logic for the Fetch stage
logic [15:0] IR_from_ROM;
logic [7:0]  RF_data_out_A, RF_data_out_B;

// Combinational logic for the Execute stage
logic [7:0]  alu_result_logic;

// Pipeline Registers and Next-State Logic
IF_EX_t IF_EX, next_IF_EX;
EX_WB_t EX_WB, next_EX_WB;

// logic to trigger the flush
logic branch_taken;

// Forwarding 
logic ForwardA, ForwardB;
logic [7:0] alu_in_A, alu_in_B;

// 1. The IF stage

// Calculates the address of next instruction and sends it to the PC (IF stage)
Program_Counter_Pipelined PC_Address (.clk(clk), .reset(reset), .OPCODE_EX(IF_EX.OPCODE), .IF_EX_PC(IF_EX.PC), 
                                   .Alu_out(alu_result_logic), .A(alu_in_A), .B(alu_in_B), .RD(IF_EX.RD), 
                                   .PC(PC), .branch_taken(branch_taken));

// Get the PC address and ouputs instruction from ROM (IF stage)
ROM_Pipelined Instruction_Memory (.PC(PC), .IR(IR_from_ROM)); 

// Read/Slices the instructions and sends them to the Register File (IF stage)
// The Register File immediately sends the data onto RF_data_out_A and RF_data_out_B
RegFile_Pipelined RegFile_Read (.clk(clk), .reset(reset), .RA(IR_from_ROM[11:8]), .RB(IR_from_ROM[7:4]), .RD(EX_WB.RD), 
                                .OPCODE_WB(EX_WB.OPCODE), .RF_data_in(EX_WB.alu_out), .RF_data_out_A(RF_data_out_A),
                                .RF_data_out_B(RF_data_out_B));

// Fill the NEXT IF_EX state combinationally 
assign next_IF_EX.IR = IR_from_ROM;
assign next_IF_EX.PC = PC;
assign next_IF_EX.OPCODE = IR_from_ROM[15:12];
assign next_IF_EX.RA = IR_from_ROM[11:8];
assign next_IF_EX.RB = IR_from_ROM[7:4];
assign next_IF_EX.RD = IR_from_ROM[3:0];
assign next_IF_EX.A  = RF_data_out_A;
assign next_IF_EX.B  = RF_data_out_B;

// Once the IF stage is completed, will enter the EX stage
// Before the EX stage, will calculate the forwarding logic
ForwardingUnit FWD_UNIT (.IF_EX_RA(IF_EX.RA), .IF_EX_RB(IF_EX.RB), .EX_WB_RD(EX_WB.RD), .EX_WB_OPCODE(EX_WB.OPCODE),
                         .ForwardA(ForwardA), .ForwardB(ForwardB));

// The Hardware Forwarding Multiplexers
// If Forward flag is 1, bypass the stale register data and grab the ALU result from the WB stage
assign alu_in_A = ForwardA ? EX_WB.alu_out : IF_EX.A;
assign alu_in_B = ForwardB ? EX_WB.alu_out : IF_EX.B;


// 2. The EX stage (ALU & PC Check)

// The ALU receives the inputs from the IF stage and calculates the ALU result
// The PC_Address is also checking for branch conditions
ALU_Pipelined ALU (.Aluin_A(alu_in_A), .Aluin_B(alu_in_B), .RA_Instant(IF_EX.RA), .RB_Instant(IF_EX.RB), 
                        .OPCODE_EX(IF_EX.OPCODE), .Alu_out(alu_result_logic), .Cout(Cout), .OF(OF));

// Clock the NEXT states into the REGISTERS sequentially
always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
        IF_EX <= '0;
        EX_WB <= '0;
    end else if (branch_taken) begin
        // THE FLUSH: A jump is happening. 
        // The instruction currently sitting in next_IF_EX is wrong.
        // We force IF_EX to 0 (which maps to NOP: 16'h0000) to kill it.
        IF_EX <= '0; 
        
        // Note: The jump instruction itself is currently in IF_EX, so it 
        // still needs to move forward into EX_WB normally!
        EX_WB <= next_EX_WB; 
    end else begin
        // Normal sequential flow
        IF_EX <= next_IF_EX;
        EX_WB <= next_EX_WB;
    end
end

// 3. The WB stage

// Fill the NEXT EX_WB state combinationally
assign next_EX_WB.alu_out = alu_result_logic;        // Grab the combinational ALU result
assign next_EX_WB.RD      = IF_EX.RD;                // Pass along the destination register
assign next_EX_WB.OPCODE   = IF_EX.OPCODE;           // Pass along the opcode


// Assign top-level outputs for physical validation debugging
assign Alu_out    = EX_WB.alu_out;
assign RF_data_in = EX_WB.alu_out;
assign OPCODE_WB  = EX_WB.OPCODE;

endmodule

module Lab5_Pipelined_tb();
logic clk, reset;
logic [3:0] OPCODE_WB;
logic [7:0] PC, Alu_out, RF_data_in;
logic Cout, OF;

integer log_file;        // File handle for logging

localparam HLT = 4'hF;

// Instantiate the Pipelined Datapath
Lab5_Pipelined TEST (
    .clk(clk), .reset(reset), .OPCODE_WB(OPCODE_WB), 
    .PC(PC), .Alu_out(Alu_out), .RF_data_in(RF_data_in), 
    .Cout(Cout),  .OF(OF)
);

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

// Log file initialization
initial begin
    log_file = $fopen("lab5_pipelined_log.csv", "w");
    $fwrite(log_file, "PC,IR,OPCODE,RA,RB,RD,WB_Data,Cout,OF\n");
end

// Log every cycle (Every cycle has an active Execute stage)
always @(negedge clk) begin
    if (!reset) begin
        // Format: %02h (8-bit), %04h (16-bit), %01h (4-bit/1-bit)
        $fwrite(log_file, "%02h,%04h,%01h,%01h,%01h,%01h,%02h,%01h,%01h\n",
                TEST.IF_EX.PC, TEST.IF_EX.IR, TEST.IF_EX.OPCODE, 
                TEST.IF_EX.RA, TEST.IF_EX.RB, TEST.IF_EX.RD, 
                RF_data_in, Cout, OF);

        // Display mirrors the pipeline layout
        $display("Time: %0t | PC(EX): %h | IR: %h | LIVE (Alu_out): %h | STORED (WB_Data): %h", 
                    $time, TEST.IF_EX.PC, TEST.IF_EX.IR, TEST.alu_result_logic, RF_data_in);
    end
end

// Check for HLT in WB state to end the simulation and close the log file
always @(posedge clk) begin
    if (OPCODE_WB == HLT) begin
        #20; // Allow final signals to settle
        $fclose(log_file);
        $display(" SUCCESS: HLT detected in Writeback stage. CSV Log saved successfully.");
        $stop;
    end
end

// Timeout to prevent infinite simulation in case of branch hazards
initial begin
    #5000;
    $display(" ERROR: Simulation timed out. Check for pipeline stalls or infinite loops.");
    $fclose(log_file);
    $stop;
end

endmodule


