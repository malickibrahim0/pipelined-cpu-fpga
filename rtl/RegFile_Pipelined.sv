module RegFile_Pipelined(
input  logic clk, reset,                            // Clock and Reset
input  logic [3:0] RA, RB, RD,                      // Register addresses for reading and writing
input  logic [3:0] OPCODE_WB,                       // Opcode from the Write-Back stage
input  logic [7:0] RF_data_in,                      // Data to write back (from ALU, available in the same cycle)
output logic [7:0] RF_data_out_A, RF_data_out_B     // Register file read outputs (with forwarding)
);

logic [7:0] RF [15:0];               // Register file

// Function that determines if the current instruction in the Write-Back stage writes to the register file
// True if OPCODE_WB is between 0x1 (LDI) and 0xC (COMP)
function automatic logic writes_to_rf(input logic [3:0] OPCODE);
    writes_to_rf = (OPCODE >= 4'h1) && (OPCODE <= 4'hC);
endfunction

// Sequential write (only if writes_to_rf is true for the current OPCODE_WB)
always_ff @(posedge clk or posedge reset) begin
    if (reset) begin 
        for (int i = 0; i < 16; i++) 
            RF[i] <= 8'h00;
    end
    else if (writes_to_rf(OPCODE_WB)) begin
        RF[RD] <= RF_data_in;
    end
        
end

// Internal Forwarding: Bypass memory if reading the active write address
// Basically intercepts the incoming data for the current cycle if the read address matches the write address 
// and the instruction writes to RF
assign RF_data_out_A = (writes_to_rf(OPCODE_WB) && (RA == RD)) ? RF_data_in : RF[RA];
assign RF_data_out_B = (writes_to_rf(OPCODE_WB) && (RB == RD)) ? RF_data_in : RF[RB];

endmodule


module RegFile_Pipelined_tb();
logic clk, reset;
logic [3:0] RA, RB, RD;
logic [3:0] OPCODE_WB;
logic [7:0] RF_data_in;
logic [7:0] RF_data_out_A, RF_data_out_B;

RegFile_Pipelined TEST (.clk(clk), .reset(reset), .RA(RA), .RB(RB), .RD(RD), 
                        .OPCODE_WB(OPCODE_WB), .RF_data_in(RF_data_in), 
                        .RF_data_out_A(RF_data_out_A), .RF_data_out_B(RF_data_out_B));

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

// Task for testing forwarding behavior
task forwarding_test();
    begin
        // Test sequence for forwarding
        RA = 4'h2; RB = $random; RD = 4'h2; OPCODE_WB = 4'h1; RF_data_in = 8'hCC; // Write to R2 and read from R2
        #5;
        
        if (RF_data_out_A == RF_data_in)
            $display("Forwarding Test Passed: A = %h, B = %h", RF_data_out_A, RF_data_out_B);
        else
            $display("Forwarding Test Failed: A = %h, B = %h", RF_data_out_A, RF_data_out_B); 
            #15; // Complete the 20ns cycle
    end
endtask

// Test sequence
initial begin
    $monitor("Time: %0t | OPCODE: %h | RA: %h | RB: %h | RD: %h | Data_in: %h | A: %h | B: %h",
                $time, OPCODE_WB, RA, RB, RD, RF_data_in, RF_data_out_A, RF_data_out_B);
                
    // Initial writes to registers
    RA = 4'h0; RB = 4'h0; RD = 4'h0; OPCODE_WB = 4'h0; RF_data_in = 8'h00; 
    
    // Wait (period + 5) to align all future changes to the negative clock edge
    #25;   
    
    OPCODE_WB = 4'h1; RD = 4'h0; RF_data_in = 8'hAA;    // Write to R0
    #20; 
    RD = 4'h1; RF_data_in = 8'hBB;                      // Write to R1
    #20;
    
    
        
    // Test no forwarding: Write to R3 but read from R0 and R1
        RD = 4'h3; RF_data_in = 8'hDD; OPCODE_WB = 4'h1; RA = 4'h0; RB = 4'h1; 
        #20;
        
    // Test no write: OPCODE_WB does not write to RF, should read old values
        RD = 4'h4; RF_data_in = 8'hEE; OPCODE_WB = 4'hF; RA = 4'h0; RB = 4'h1; 
        #20;
    
    forwarding_test();

    $finish;
end
endmodule