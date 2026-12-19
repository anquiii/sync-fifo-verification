`timescale 1ns/1ps
module tb_sync_fifo;
    localparam DEPTH = 8; 
    localparam WIDTH = 8; 

    reg               clk,
                      rstn,
                      rd_en, 
                      wr_en; 
    reg [WIDTH-1:0]   din; 
    wire[WIDTH-1:0]   dout;
    wire              empty; 
    wire              full; 

    integer errors = 0;
    reg [WIDTH-1:0] r1, r2, r3; 
    integer i; 

    // Instantiate sync_fifo (named "dut") and connect the ports

    sync_fifo #(.DEPTH(DEPTH), .WIDTH(WIDTH)) dut (.clk(clk),
                   .rstn(rstn), 
                   .wr_en(wr_en), 
                   .rd_en(rd_en), 
                   .din(din), 
                   .dout(dout), 
                   .full(full), 
                   .empty(empty)
    );

    // Clock
    initial clk = 0;
    always #5 clk = ~clk;

    // Waveform dump for gtkwave
    initial begin
        $dumpfile("tb_sync_fifo.vcd");
        $dumpvars(0, tb_sync_fifo);
    end 

    // Check helper: compares a value to what you expected
    task automatic check(input [63:0] actual, input [63:0] expected, input [8*32-1:0] name);
        if (actual !== expected) begin
            $display("FAIL: %0s  got %0d, expected %0d", name, actual, expected);
            errors = errors + 1;
        end
    endtask 

        //TASK: Write word on on falling edge 
        // I chose falling edge to avoid race condition (wr_en and din rising)
        task automatic write_word(input [WIDTH-1:0] data);
            begin 
                @(negedge clk); 
                wr_en = 1; 
                din = data; 
                $display($time, " write_word din = %0d", din); 
                @(negedge clk); 
                wr_en = 0; 
            end 
        endtask 

        // TASK 2: Read word on falling edge
        task automatic read_word(output [WIDTH-1:0] data); 
            begin 
                @(negedge clk); 
                rd_en = 1; 
                @(negedge clk); 
                rd_en = 0; 
                data = dout; 
                 $display($time, " read_word dout = %0d", dout); 
            end 
        endtask

        initial begin 
        // Reset sequence
        rstn = 0; 
        wr_en = 0; 
        rd_en = 0; 
        din = 0; 
        repeat (3) @(negedge clk); // Wait 3 clock cycles and release rstn on negedge

        // ---------- TEST #1: RESET STATE ---------- 
        // Check that after a rest, empty is true and full is false 
        $display("Test 1: Reset state"); 
        check(empty, 1, "T1 empty during RST");
        check(full, 0, "T1 full during RST");

        rstn = 1; // Release RESET to check empty and full
        @(negedge clk); 
        check(empty, 1, "T1 empty after RST");
        check(full, 0, "T1 full after RST");


        // ---------- TEST #2: FIFO Order Test ---------- 
           // write_word 3 times, read_word 3 times,
           // check that order and that empty is true
        $display("TEST 2: FIFO Order"); 
        write_word(1); 
        write_word(10); 
        write_word(100);

        read_word(r1);  check(r1,1, "T2 first out"); 
        read_word(r2);  check(r2,10, "T2 first out"); 
        read_word(r3);  check(r3,100, "T2 first out"); 
        check(empty, 1, "T2 empty after reads"); 

        // ---------- TEST #3: FULL Test ---------- 
        // for loop to write 8 values 
        // check full is true, empty is false 

         
        $display("TEST 3: Fill up, write when full");
        for (i = 0; i<DEPTH; i=i+1)
            write_word(100+i); 

        check(empty, 0, "T3 not empty after 8 writes"); 
        check(full, 1, "T3 full after 8 writes"); 
    
        write_word(99);  
        check(full, 1, "T3 still full after extra write"); 
            

        // ---------- TEST #4: Read all entries, check empty ---------- 
        // Read 8 times
        // Check empty is true, full is false 
        $display("TEST 4: Read all entires check empty flag"); 

        for(i=0; i<DEPTH; i=i+1) begin
            read_word(r1); 
            check(r1, 100+i, "T4 drain order"); 
        end 
        check(empty, 1, "T4 empty after drain"); 
        check(full, 0, "T4 not full after drain"); 

        r2 = dout; // dout before extra read
        read_word(r3); 
        check(r3, r2, "T4 dout unchanged on empty read"); 
        check(empty, 1, "T4 still empty after extra read"); 

        // ---------- TEST #5: Read and write in same cycle ---------- 
        // Write two values
        // On falling edge, wr_en = 1, din = 3, AND rd_en = 1
        // Check dout == 1 (oldest value came out)
        //Empty is false, full is false
        //Read twice more, check 2 and 3, and empty is true 

        $display("TEST 5: Simultaneous read and write"); 
        write_word(1); 
        write_word(2); 

        // Write of 3 and read simultaneously 
        @(negedge clk);
            wr_en = 1; 
            din = 3; 
            rd_en = 1; 
        @(negedge clk);
        // Turns both off so next rising ege doesn't write/read again
            wr_en = 0; 
            rd_en = 0; 

            
        check(dout,  1, "T5 oldest value out");
        check(empty, 0, "T5 not empty");
        check(full,  0, "T5 not full");

        read_word(r2);  check(r2, 2, "T5 second out");
        read_word(r3);  check(r3, 3, "T5 third out");
        check(empty, 1, "T5 empty at end");


        if (errors == 0) $display("PASS: all tests passed");
        else             $display("FAIL: %0d errors", errors);
        $finish;
    end
endmodule