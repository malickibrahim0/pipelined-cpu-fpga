module ForwardingUnit(
input  logic [3:0] IF_EX_RA, IF_EX_RB,
input  logic [3:0] EX_WB_RD,
input  logic [3:0] EX_WB_OPCODE,
output logic ForwardA, 
output logic ForwardB
);

localparam LDI = 4'h1;
localparam COMP = 4'hC;
localparam NOP = 4'h0;
logic WB_writes;


// Determine if the instruction in the WB stage actually writes to a register.
// OPCODEs from 1 (LDI) through C (COMP) write to the Register File.
always_comb begin
    WB_writes = (EX_WB_OPCODE >= LDI) && (EX_WB_OPCODE <= COMP);
end

// Forwarding logic
always_comb begin
    ForwardA = 1'b0;
    ForwardB = 1'b0;

    
    if(WB_writes && (EX_WB_RD != NOP)) begin
        // If WB is writing to a register, and that register matches the A input
        if (WB_writes && (EX_WB_RD == IF_EX_RA)) begin
            ForwardA = 1'b1;
        end
        // If WB is writing to a register, and that register matches the B input
        if (WB_writes && (EX_WB_RD == IF_EX_RB)) begin
            ForwardB = 1'b1;
        end
    end
end

endmodule

module ForwardingUnit_tb();
logic [3:0] IF_EX_RA, IF_EX_RB;
logic [3:0] EX_WB_RD;
logic [3:0] EX_WB_OPCODE;
logic ForwardA, ForwardB;

localparam LDI = 4'h1;
localparam COMP = 4'hC;
localparam CMPJ = 4'hD;
localparam NOP = 4'h0;

ForwardingUnit TEST (.IF_EX_RA(IF_EX_RA), .IF_EX_RB(IF_EX_RB), 
                     .EX_WB_RD(EX_WB_RD), .EX_WB_OPCODE(EX_WB_OPCODE), 
                     .ForwardA(ForwardA), .ForwardB(ForwardB));



initial begin
$monitor("Time: %0t | OPCODE: %01h | RD: %01h | RA: %01h | RB: %01h || FwdA: %b | FwdB: %b", 
              $time, EX_WB_OPCODE, EX_WB_RD, IF_EX_RA, IF_EX_RB, ForwardA, ForwardB);

    // Initialize inputs
    EX_WB_OPCODE = NOP;
    EX_WB_RD = 4'h0;
    IF_EX_RA = 4'h0;
    IF_EX_RB = 4'h0;
    #10;

    // Test Case 1: Forwarding to A (RD = RA)
    EX_WB_OPCODE = LDI;
    EX_WB_RD = 4'hA;
    IF_EX_RA = 4'hA;
    IF_EX_RB = 4'hB;
    #10;

    // Test Case 2: Forwarding to B (RD = RB)
    EX_WB_OPCODE = COMP;
    EX_WB_RD = 4'hB;
    IF_EX_RA = 4'hA;
    IF_EX_RB = 4'hB;
    #10;

    // Test Case 3: Invalid Write / Branch (RD matches, but no write occurs)
    EX_WB_OPCODE = CMPJ;
    EX_WB_RD = 4'hB;
    IF_EX_RA = 4'hA;
    IF_EX_RB = 4'hB;
    #10;
    
    // Test Case 4: Dual Forwarding (Both RA and RB need the same value)
    EX_WB_OPCODE = LDI;
    EX_WB_RD = 4'hC;
    IF_EX_RA = 4'hC;
    IF_EX_RB = 4'hC;
    #10;

    // Test Case 5: Register 0 Trap (Write to R0 should be ignored)
    EX_WB_OPCODE = LDI;
    EX_WB_RD = 4'h0;
    IF_EX_RA = 4'h0;
    IF_EX_RB = 4'h0;
    #10;

    $stop;



end

endmodule