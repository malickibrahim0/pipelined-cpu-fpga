module Lab5_Pipelined_TB();

logic clk, reset;
logic [3:0] OPCODE_WB;
logic [7:0] PC, Alu_out, RF_data_in;
logic Cout, OF;

// Instantiate the Pipelined Top Module
Lab5_Pipelined DUT (
    .clk(clk),
    .reset(reset),
    .OPCODE_WB(OPCODE_WB),
    .PC(PC),
    .Alu_out(Alu_out),
    .RF_data_in(RF_data_in),
    .Cout(Cout),
    .OF(OF)
);

initial clk = 1'b0;
always #5 clk = ~clk;

localparam HLT = 4'hF;
integer log_file;

initial begin
    log_file = $fopen("lab5_Pipelined_log.csv", "w");
    $fwrite(log_file, "PC,IR,OPCODE,RA,RB,RD,Alu_out,Cout,OF\n");
end

// Option A Logging: Trigger when a valid instruction is actively in the EX stage
always @(posedge clk) begin
    if (!reset && DUT.IF_EX.OPCODE != 4'h0 && DUT.IF_EX.OPCODE != HLT) begin
        $fwrite(log_file, "%02h,%04h,%01h,%01h,%01h,%01h,%02h,%b,%b\n",
                DUT.IF_EX.PC,
                DUT.IF_EX.IR,
                DUT.IF_EX.OPCODE,
                DUT.IF_EX.RA,
                DUT.IF_EX.RB,
                DUT.IF_EX.RD,
                DUT.alu_result_logic, // Combinational output directly from ALU
                Cout,
                OF);
    end
end

initial begin
    $display("=============================================================");
    $display("Lab 5 Testbench - Pipelined RISC Microprocessor");
    $display("=============================================================");

    //--- Reset ---
    reset = 1'b1;
    repeat(3) @(posedge clk);
    reset = 1'b0;
    @(posedge clk);

    $display("Reset complete. PC = %h", PC);
    $display("-------------------------------------------------------------");
    $display("Running program...");
    $display("-------------------------------------------------------------");

    //--- Monitor: print valid write-backs to the console for visibility ---
    fork
        forever begin
            @(posedge clk);
            if (!reset && DUT.EX_WB.OPCODE != 4'h0) begin
                $display("WB_OPCODE=%h  Alu_WB=%02h  Cout=%b  OF=%b",
                            DUT.EX_WB.OPCODE, DUT.EX_WB.alu_out, Cout, OF);
            end
        end
    join_none

    //--- Run until HLT or timeout ---
    fork
        // Watch for HLT reaching the WB stage
        begin
            wait(DUT.EX_WB.OPCODE == HLT);
            // Drain the pipeline
            repeat(2) @(posedge clk);
            $display("-------------------------------------------------------------");
            $display("HLT reached in Write-Back stage. Pipeline drained.");
        end

        // Timeout safety
        begin
            repeat(500) @(posedge clk);
            $display("TIMEOUT: 500 clocks reached without HLT");
        end
    join_any
    disable fork;

    //--- Dump register file contents ---
    $display("-------------------------------------------------------------");
    $display("Final Register File:");
    $display("-------------------------------------------------------------");
    for (int i = 0; i < 16; i++) begin
        $display("  R%-2d = 0x%02h (%0d)", i,
                    DUT.regfile_inst.RF[i],
                    DUT.regfile_inst.RF[i]);
    end

        //--- Spot checks against golden values ---
    $display("-------------------------------------------------------------");
    $display("Golden Value Checks:");
    $display("-------------------------------------------------------------");

    check_reg(0,  8'h37, "Fib prev (55)");
    check_reg(1,  8'h59, "Fib current (89)");
    check_reg(2,  8'h0A, "Loop counter");
    check_reg(3,  8'h0A, "Loop limit");
    check_reg(4,  8'h59, "Temp (last ADD)");
    check_reg(5,  8'h59, "Copy of R4");
    check_reg(6,  8'h08, "89 / 10");
    check_reg(7,  8'h50, "8 * 10");
    check_reg(8,  8'h4F, "89 - 10");
    check_reg(9,  8'h0C, "10 + 2");
    check_reg(10, 8'h0B, "12 - 1");
    check_reg(11, 8'h0A, "11 - 1");
    check_reg(12, 8'h45, "0x0A ^ 0x4F");
    check_reg(13, 8'hA2, "~(0x45 | 0x59)");
    check_reg(14, 8'h00, "(unused)");
    check_reg(15, 8'h5D, "~0xA2");

    // Close log file
    $fclose(log_file);
    $display("-------------------------------------------------------------");
    $display("CSV log written to lab5_log.csv");
    $display("=============================================================");

    $stop;
end

//=============================================================================
// Check Task
//=============================================================================
task check_reg(input int reg_num, input logic [7:0] expected, input string desc);
    logic [7:0] actual;
    actual = DUT.regfile_inst.RF[reg_num];
    if (actual === expected)
        $display("  PASS: R%-2d = 0x%02h  (%s)", reg_num, actual, desc);
    else
        $display("  FAIL: R%-2d = 0x%02h, expected 0x%02h  (%s)",
                 reg_num, actual, expected, desc);
endtask

endmodule

module Lab5_Compare_TB();

    logic clk, reset;
    integer fsm_log, pipe_log;

    // FSM outputs
    logic [3:0] fsm_opcode;
    logic [1:0] fsm_state;
    logic [7:0] fsm_pc, fsm_alu_out, fsm_w_reg;
    logic fsm_cout, fsm_of;

    // Pipeline outputs
    logic [3:0] pipe_opcode_wb;
    logic [7:0] pipe_pc, pipe_alu_out, pipe_rf_data_in;
    logic pipe_cout, pipe_of;

    // Completion flags
    logic fsm_done  = 1'b0;
    logic pipe_done = 1'b0;

    // 1. Instantiate the FSM Processor
    lab5 DUT_FSM (
        .clk(clk),
        .reset(reset),
        .OPCODE(fsm_opcode),
        .State(fsm_state),
        .PC(fsm_pc),
        .Alu_out(fsm_alu_out),
        .W_Reg(fsm_w_reg),
        .Cout(fsm_cout),
        .OF(fsm_of)
    );

    // 2. Instantiate the Pipelined Processor
    Lab5_Pipelined DUT_PIPE (
        .clk(clk),
        .reset(reset),
        .OPCODE_WB(pipe_opcode_wb),
        .PC(pipe_pc),
        .Alu_out(pipe_alu_out),
        .RF_data_in(pipe_rf_data_in),
        .Cout(pipe_cout),
        .OF(pipe_of)
    );

    // Clock
    initial clk = 1'b0;
    always #5 clk = ~clk;

    // Open two separate log files, one per processor
    initial begin
        fsm_log  = $fopen("FSM_Commit_Log.csv",  "w");
        pipe_log = $fopen("Pipe_Commit_Log.csv", "w");
        $fwrite(fsm_log,  "Time,PC,Opcode,ALU,W_Reg,R0,R1,R2,R3,R4,R6\n");
        $fwrite(pipe_log, "Time,PC,Opcode_WB,ALU,RF_data_in,R0,R1,R2,R3,R4,R6\n");
    end

    // FSM logging: one row per committed instruction (RWB stage, State == 2)
    // This keeps FSM log aligned per-instruction even though it takes 3 cycles each.
    always @(negedge clk) begin
        if (!reset && !fsm_done && fsm_state == 2'b10) begin
            $fwrite(fsm_log, "%0t,%02h,%01h,%02h,%02h,%02h,%02h,%02h,%02h,%02h,%02h\n",
                $time,
                DUT_FSM.PC,
                DUT_FSM.OPCODE,
                DUT_FSM.Alu_out,
                DUT_FSM.W_Reg,
                DUT_FSM.regfile_inst.RF[0],
                DUT_FSM.regfile_inst.RF[1],
                DUT_FSM.regfile_inst.RF[2],
                DUT_FSM.regfile_inst.RF[3],
                DUT_FSM.regfile_inst.RF[4],
                DUT_FSM.regfile_inst.RF[6]
            );
        end
    end

    // Pipeline logging: every cycle until halt.
    // After pipeline fill, each cycle commits one instruction in WB.
    always @(negedge clk) begin
        if (!reset && !pipe_done) begin
            $fwrite(pipe_log, "%0t,%02h,%01h,%02h,%02h,%02h,%02h,%02h,%02h,%02h,%02h\n",
                $time,
                DUT_PIPE.PC,
                DUT_PIPE.OPCODE_WB,
                DUT_PIPE.Alu_out,
                DUT_PIPE.RF_data_in,
                DUT_PIPE.regfile_inst.RF[0],
                DUT_PIPE.regfile_inst.RF[1],
                DUT_PIPE.regfile_inst.RF[2],
                DUT_PIPE.regfile_inst.RF[3],
                DUT_PIPE.regfile_inst.RF[4],
                DUT_PIPE.regfile_inst.RF[6]
            );
        end
    end

    // Halt detection and final regfile comparison
    always @(posedge clk) begin
        if (!reset) begin
            if (fsm_opcode     == 4'hF) fsm_done  <= 1'b1;
            if (pipe_opcode_wb == 4'hF) pipe_done <= 1'b1;
        end

        if (fsm_done && pipe_done) begin
            $display("=================================================");
            $display("RACE COMPLETE at time %0t", $time);
            $display("=================================================");
            $display(" Reg |  FSM  |  Pipe  | Match");
            $display("-----|-------|--------|------");
            print_reg(0);
            print_reg(1);
            print_reg(2);
            print_reg(3);
            print_reg(4);
            print_reg(6);
            $display("=================================================");

            if (DUT_FSM.regfile_inst.RF[0] === DUT_PIPE.regfile_inst.RF[0] &&
                DUT_FSM.regfile_inst.RF[1] === DUT_PIPE.regfile_inst.RF[1] &&
                DUT_FSM.regfile_inst.RF[2] === DUT_PIPE.regfile_inst.RF[2] &&
                DUT_FSM.regfile_inst.RF[3] === DUT_PIPE.regfile_inst.RF[3] &&
                DUT_FSM.regfile_inst.RF[4] === DUT_PIPE.regfile_inst.RF[4] &&
                DUT_FSM.regfile_inst.RF[6] === DUT_PIPE.regfile_inst.RF[6])
                $display("SUCCESS: Architectures match perfectly.");
            else
                $display("FAILURE: Regfile mismatch (see table above).");

            $display("=================================================");
            $fclose(fsm_log);
            $fclose(pipe_log);
            $stop;
        end
    end

    // Per-register print task (keeps the compare block readable)
    task print_reg(input int idx);
        $display("  R%0d |  %02h   |   %02h   | %s",
            idx,
            DUT_FSM.regfile_inst.RF[idx],
            DUT_PIPE.regfile_inst.RF[idx],
            (DUT_FSM.regfile_inst.RF[idx] === DUT_PIPE.regfile_inst.RF[idx]) ? "OK" : "FAIL");
    endtask

    // Stimulus
    initial begin
        reset = 1;
        #20 reset = 0;

        // Bumped timeout. FSM takes ~3x pipelined wall-clock, so give it room.
        #10000;
        $display("TIMEOUT at time %0t", $time);
        $display("fsm_done=%b, pipe_done=%b", fsm_done, pipe_done);
        $fclose(fsm_log);
        $fclose(pipe_log);
        $stop;
    end

endmodule