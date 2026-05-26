module ALU_Pipelined(
input  logic [7:0] Aluin_A, Aluin_B,
input  logic [3:0] RA_Instant, RB_Instant,
input  logic [3:0] OPCODE_EX,    
output logic [7:0] Alu_out,
output logic Cout,
output logic OF
);

logic [8:0] Result [0:15];          
logic [8:0] mux_out;                
logic is_add, is_sub, add_OF, sub_OF;

always_comb begin
    // Default assignment to prevent latches 
    for (int i = 0; i < 16; i++) begin
        Result[i] = 9'h000;
end

    Result[0] = 9'h000;                                                // 0: NOP
    Result[1] = {1'b0, RA_Instant, RB_Instant};                        // 1: LDI (Treats RA/RB as values)
    Result[2] = {1'b0, Aluin_A} + {1'b0, Aluin_B};                     // 2: ADD
    Result[3] = {1'b0, Aluin_A} - {1'b0, Aluin_B};                     // 3: SUB
    Result[4] = {1'b0, Aluin_A} + {5'b0, RB_Instant};                  // 4: ADI (Immediate value)
    Result[5] = {1'b0, Aluin_A * Aluin_B};                             // 5: MUL (Uses built-in *)
    Result[6] = (Aluin_B == 0) ? 9'h000 : {1'b0, Aluin_A / Aluin_B};   // 6: DIV (Uses built-in /)
    Result[7] = {1'b0, Aluin_B} - 9'h001;                              // 7: DEC
    Result[8] = {1'b0, Aluin_B} + 9'h001;                              // 8: INC
    Result[9] = {1'b0, ~(Aluin_A | Aluin_B)};                          // 9: NOR
    Result[10] = {1'b0, ~(Aluin_A & Aluin_B)};                         // A: NAND
    Result[11] = {1'b0, Aluin_A ^ Aluin_B};                            // B: XOR
    Result[12] = {1'b0, ~Aluin_B};                                     // C: COMP
    Result[13] = 9'h000;                                               // D: CMPJ
    Result[14] = {1'b0, RA_Instant, RB_Instant};                       // E: JMP
    Result[15] = 9'h000;                                               // F: HLT
    
    // Overflow Logic uses the Execute stage opcode
    is_add  = (OPCODE_EX == 4'h2) || (OPCODE_EX == 4'h4) || (OPCODE_EX == 4'h8); // ADD, ADI, INC
    is_sub  = (OPCODE_EX == 4'h3) || (OPCODE_EX == 4'h7);                        // SUB, DEC
    
    add_OF = (Aluin_A[7] == Aluin_B[7]) && (Aluin_A[7] != mux_out[7]);           // OF for addition
    sub_OF = (Aluin_A[7] != Aluin_B[7]) && (Aluin_A[7] != mux_out[7]);           // OF for subtraction
end

// 16:1 MUX to select the appropriate result based on the Execute stage opcode
MUX16_Bit #(9) Mux (.data(Result), .sel(OPCODE_EX), .out(mux_out));

// Final Output Assignments
assign Alu_out = mux_out[7:0];
// Cout is only relevant for addition and subtraction operations and is determined by the Execute stage opcode
assign Cout = ((OPCODE_EX >= 4'h2 && OPCODE_EX <= 4'h4) || (OPCODE_EX >= 4'h7 && OPCODE_EX <= 4'h8)) ? mux_out[8] : 1'b0;
// Overflow is also determined by the Execute stage opcode
assign OF = (is_add & add_OF) | (is_sub & sub_OF);

endmodule

module ALU_Pipelined_tb();
logic [7:0] Aluin_A, Aluin_B;
logic [3:0] RA_Instant, RB_Instant, OPCODE_EX;
logic [7:0] Alu_out;
logic Cout, OF;




ALU_Pipelined TEST (.Aluin_A(Aluin_A), .Aluin_B(Aluin_B), .RA_Instant(RA_Instant), .RB_Instant(RB_Instant), 
                    .OPCODE_EX(OPCODE_EX), .Alu_out(Alu_out), .Cout(Cout), .OF(OF));

task randomize_inputs();
    begin
        for (int i = 0; i < 16; i++) begin
            OPCODE_EX = i;
            // Randomize the inputs for the ALU operations
            // % 256 to stay within 8-bit range for Aluin_A and Aluin_B
            // % 16 to stay within 4 bits range for RA_Instant and RB_Instant
            Aluin_A = $random % 256;
            Aluin_B = $random % 256;
            RA_Instant = $random % 16;
            RB_Instant = $random % 16;
            #10; // Wait for outputs to stabilize
            $display("OPCODE: %h, Aluin_A: %h, Aluin_B: %h, RA: %h, RB: %h, Alu_out: %h, Cout: %h, OF: %h", 
                     OPCODE_EX, Aluin_A, Aluin_B, RA_Instant, RB_Instant, Alu_out, Cout, OF);
        end
    end
endtask

// Cross reference result with a calculator for verification
initial begin
        randomize_inputs(); // Start the testing loop
        $finish;            // End the simulation safely
    end


endmodule