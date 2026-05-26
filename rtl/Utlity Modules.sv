module MUX41 #(parameter N = 8)(
input logic [N-1:0] A, B, C, D,
input logic [1:0] Sel,
output logic [N-1:0] F
);

always_comb begin
    F = {N{1'b0}};
    case(Sel)
        2'b00: F = A;
        2'b01: F = B;
        2'b10: F = C;
        2'b11: F = D;
        default: F = {N{1'b0}};
    endcase
end
endmodule


module MUX16_Bit #(parameter N = 8)(
input logic [N-1:0] data [0:15],
input logic [3:0] sel,
output logic [N-1:0] out
);

// Intermediate wires for the first stage
logic [N-1:0] mux_stage1 [0:3];

// First stage: Four 4-to-1 MUXes selected by sel[1:0]
MUX41 #(N) Mux0 (.A(data[0]),  .B(data[1]),  .C(data[2]),  .D(data[3]),  .Sel(sel[1:0]), .F(mux_stage1[0]));
MUX41 #(N) Mux1 (.A(data[4]),  .B(data[5]),  .C(data[6]),  .D(data[7]),  .Sel(sel[1:0]), .F(mux_stage1[1]));
MUX41 #(N) Mux2 (.A(data[8]),  .B(data[9]),  .C(data[10]), .D(data[11]), .Sel(sel[1:0]), .F(mux_stage1[2]));
MUX41 #(N) Mux3 (.A(data[12]), .B(data[13]), .C(data[14]), .D(data[15]), .Sel(sel[1:0]), .F(mux_stage1[3]));

// Second stage: One 4-to-1 MUX selected by sel[3:2]
MUX41 #(N) Mux_Final (.A(mux_stage1[0]), .B(mux_stage1[1]), .C(mux_stage1[2]), .D(mux_stage1[3]), .Sel(sel[3:2]), .F(out));

endmodule


module DReg #(parameter N = 8)(
input logic clk, reset, enable,
input logic [N-1:0] D,
output logic [N-1:0] Q
);

always_ff @(posedge clk or posedge reset) begin
    if (reset)
        Q <= {N{1'b0}};
    else if (enable)
        Q <= D;
end
endmodule

module ASCII27Seg(input [7:0] AsciiCode, output logic [6:0] HexSeg);
always_comb
begin
    HexSeg = 7'd0; // initialization of variable HexSeg, not optional
    case (AsciiCode)
//     A
    8'h41 : HexSeg[3] = 1'b1;
//     a
    8'h61 : HexSeg[3] = 1'b1;
//     B
    8'h42 :
        begin
            HexSeg[0] = 1'b1; 
            HexSeg[1] = 1'b1; 
        end
//     b
    8'h62 : 
        begin
            HexSeg[0] = 1'b1; 
            HexSeg[1] = 1'b1; 
        end
//     C
    8'h43 : 
        begin
            HexSeg[1] = 1'b1; 
            HexSeg[2] = 1'b1; 
            HexSeg[6] = 1'b1;
        end
//     c
    8'h63 : 
        begin
            HexSeg[1] = 1'b1; 
            HexSeg[2] = 1'b1; 
            HexSeg[6] = 1'b1;
        end
//     D
    8'h44 : 
        begin
            HexSeg[0] = 1'b1; 
            HexSeg[5] = 1'b1;
        end
//     d
    8'h64 : 
        begin
            HexSeg[0] = 1'b1; 
            HexSeg[5] = 1'b1;
        end
//     E
    8'h45 : 
        begin
            HexSeg[1] = 1'b1;
            HexSeg[2] = 1'b1;
        end
//     e
    8'h65 : 
        begin
            HexSeg[1] = 1'b1; 
            HexSeg[2] = 1'b1;
        end
//     F
    8'h46 : 
        begin
            HexSeg[1] = 1'b1; 
            HexSeg[2] = 1'b1; 
            HexSeg[3] = 1'b1;
        end
//     f
    8'h66 : 
        begin
            HexSeg[1] = 1'b1; 
            HexSeg[2] = 1'b1; 
            HexSeg[3] = 1'b1;
        end
//     G
    8'h47 : HexSeg[4] = 1'b1;
    
//     g
    8'h67 : HexSeg[4] = 1'b1;
//     H
    8'h48 : 
        begin
            HexSeg[0] = 1'b1; 
            HexSeg[3] = 1'b1;
        end
//     h
    8'h68 : 
        begin
            HexSeg[0] = 1'b1; 
            HexSeg[3] = 1'b1;
        end
//     I
    8'h49 : 
        begin
            HexSeg[0] = 1'b1; 
            HexSeg[1] = 1'b1; 
            HexSeg[2] = 1'b1; 
            HexSeg[3] = 1'b1; 
            HexSeg[6] = 1'b1;
        end
//     i
    8'h69 : 
        begin
            HexSeg[0] = 1'b1; 
            HexSeg[1] = 1'b1; 
            HexSeg[2] = 1'b1; 
            HexSeg[3] = 1'b1; 
            HexSeg[6] = 1'b1;
        end
//     J
    8'h4A : 
        begin
            HexSeg[0] = 1'b1; 
            HexSeg[5] = 1'b1; 
            HexSeg[6] = 1'b1;
        end
//     j
    8'h6A : 
        begin
            HexSeg[0] = 1'b1; 
            HexSeg[5] = 1'b1; 
            HexSeg[6] = 1'b1;
        end
//     K
    8'h4B : 
        begin
            HexSeg[0] = 1'b1; 
            HexSeg[3] = 1'b1; 
        end
//     k
    8'h6B : 
        begin
            HexSeg[0] = 1'b1; 
            HexSeg[3] = 1'b1;
        end
//     L
    8'h4C : 
        begin
            HexSeg[0] = 1'b1; 
            HexSeg[1] = 1'b1; 
            HexSeg[2] = 1'b1; 
            HexSeg[6] = 1'b1;
        end
//     l
    8'h6C : 
        begin
            HexSeg[0] = 1'b1; 
            HexSeg[1] = 1'b1; 
            HexSeg[2] = 1'b1; 
            HexSeg[6] = 1'b1;
        end
//     M
    8'h4D : 
        begin
            HexSeg[1] = 1'b1; 
            HexSeg[3] = 1'b1; 
            HexSeg[5] = 1'b1; 
            HexSeg[6] = 1'b1;
        end
//     m
    8'h6D : 
        begin
            HexSeg[1] = 1'b1; 
            HexSeg[3] = 1'b1; 
            HexSeg[5] = 1'b1; 
            HexSeg[6] = 1'b1;
        end
//     N
    8'h4E : 
        begin
            HexSeg[0] = 1'b1; 
            HexSeg[1] = 1'b1; 
            HexSeg[3] = 1'b1; 
            HexSeg[5] = 1'b1;
        end
//     n
    8'h6E : 
        begin
            HexSeg[0] = 1'b1; 
            HexSeg[1] = 1'b1; 
            HexSeg[3] = 1'b1; 
            HexSeg[5] = 1'b1;
        end
//     O
    8'h4F : HexSeg[6] = 1'b1; 
//     o
    8'h6F : HexSeg[6] = 1'b1; 
//     P
    8'h50 : 
        begin
            HexSeg[2] = 1'b1; 
            HexSeg[3] = 1'b1; 
        end
//     p
    8'h70 : 
        begin
            HexSeg[2] = 1'b1; 
            HexSeg[3] = 1'b1;
        end
//     Q
    8'h51 : 
        begin
            HexSeg[3] = 1'b1; 
            HexSeg[4] = 1'b1;       
        end
//     q
    8'h71 : 
        begin
            HexSeg[3] = 1'b1; 
            HexSeg[4] = 1'b1;              
        end
//     R
    8'h52 : 
        begin
            HexSeg[0] = 1'b1;
            HexSeg[1] = 1'b1; 
            HexSeg[2] = 1'b1; 
            HexSeg[3] = 1'b1; 
            HexSeg[5] = 1'b1;      
        end
//     r
    8'h72 : 
        begin
            HexSeg[0] = 1'b1; 
            HexSeg[1] = 1'b1; 
            HexSeg[2] = 1'b1; 
            HexSeg[3] = 1'b1; 
            HexSeg[5] = 1'b1;  
        end
//     S
    8'h53 : 
        begin
            HexSeg[1] = 1'b1; 
            HexSeg[4] = 1'b1;  
        end
//     s
    8'h73 : 
        begin
            HexSeg[1] = 1'b1; 
            HexSeg[4] = 1'b1;  
        end
//     T
    8'h54 : 
        begin
            HexSeg[0] = 1'b1; 
            HexSeg[1] = 1'b1; 
            HexSeg[2] = 1'b1;
        end
//     t
    8'h74 : 
        begin
            HexSeg[0] = 1'b1; 
            HexSeg[1] = 1'b1; 
            HexSeg[2] = 1'b1;
        end
//     U
    8'h55 : 
        begin
            HexSeg[0] = 1'b1; 
            HexSeg[6] = 1'b1; 
        end
//     u
    8'h75 : 
        begin
            HexSeg[0] = 1'b1; 
            HexSeg[6] = 1'b1;
        end
//     V
    8'h56 : 
        begin
            HexSeg[0] = 1'b1; 
            HexSeg[1] = 1'b1; 
            HexSeg[5] = 1'b1; 
            HexSeg[6] = 1'b1;
        end
//     v
    8'h76 : 
        begin
            HexSeg[0] = 1'b1; 
            HexSeg[1] = 1'b1; 
            HexSeg[5] = 1'b1; 
            HexSeg[6] = 1'b1;
        end
//     W
    8'h57 : 
        begin
            HexSeg[0] = 1'b1; 
            HexSeg[2] = 1'b1; 
            HexSeg[4] = 1'b1; 
            HexSeg[6] = 1'b1;        
        end
//     w
    8'h77 : 
        begin
            HexSeg[0] = 1'b1; 
            HexSeg[2] = 1'b1; 
            HexSeg[4] = 1'b1; 
            HexSeg[6] = 1'b1;
        end
//     X
    8'h58 : 
        begin
            HexSeg[0] = 1'b1; 
            HexSeg[3] = 1'b1;  
        end
//     x
    8'h78 : 
        begin
            HexSeg[0] = 1'b1; 
            HexSeg[3] = 1'b1;
        end
//     Y
    8'h59 : 
        begin
            HexSeg[0] = 1'b1; 
            HexSeg[4] = 1'b1;        
        end
//     y
    8'h79 : 
        begin
            HexSeg[0] = 1'b1; 
            HexSeg[4] = 1'b1;
        end
//     Z
    8'h5A : 
        begin
            HexSeg[2] = 1'b1; 
            HexSeg[5] = 1'b1;        
        end
//     z
    8'h7A : 
        begin
            HexSeg[2] = 1'b1; 
            HexSeg[5] = 1'b1;  
        end
//     0
    8'h30 : HexSeg[6] = 1'b1;
//     1
    8'h31 : 
        begin
            HexSeg[0] = 1'b1; 
            HexSeg[3] = 1'b1; 
            HexSeg[4] = 1'b1; 
            HexSeg[5] = 1'b1; 
            HexSeg[6] = 1'b1;        
        end
//     2
    8'h32 : 
        begin
            HexSeg[2] = 1'b1; 
            HexSeg[5] = 1'b1;        
        end
//     3
    8'h33 : 
        begin
            HexSeg[4] = 1'b1; 
            HexSeg[5] = 1'b1;        
        end
//     4
    8'h34 : 
        begin
            HexSeg[0] = 1'b1; 
            HexSeg[3] = 1'b1; 
            HexSeg[4] = 1'b1;
        end
//     5
    8'h35 : 
        begin
            HexSeg[1] = 1'b1;
            HexSeg[4] = 1'b1;        
        end
//     6
    8'h36 : HexSeg[1] = 1'b1;
//     7
    8'h37 : 
        begin
            HexSeg[3] = 1'b1; 
            HexSeg[4] = 1'b1; 
            HexSeg[5] = 1'b1; 
            HexSeg[6] = 1'b1; 
        end
//     8
    8'h38 : HexSeg = 7'd0; 
//     9
    8'h39 : HexSeg[4] = 1'b1;   
//  turn all the bits off by default 
    default : HexSeg = 7'b111_1111;
    endcase
end
endmodule

