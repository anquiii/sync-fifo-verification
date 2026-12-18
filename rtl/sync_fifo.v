module sync_fifo #(parameter DEPTH=8, WIDTH=8)
(
    input                   rstn, // Active Low Reset
                            clk,  // Clock
                            wr_en, // Write enable
                            rd_en, // Read enable

    input      [WIDTH-1:0]  din, // Data written into FIFO
    output reg [WIDTH-1:0]  dout, // Data read from FIFO 
     // OUTPUT needs to be reg because it gets its value from always block 
    output                  empty, // FIFO empty when HIGH
    output                  full // FIFO full when HIGH 
); 

    reg [$clog2(DEPTH)-1:0] wr_ptr, rd_ptr; // Write and Read address
    reg [WIDTH-1:0]         mem [0:DEPTH-1]; // Storage array with DEPTH entires, each WIDTH bits
    reg [$clog2(DEPTH):0]   count; // Extra bit number to discern FULL vs EMPTY

// HELPER signals for READ and WRITE 

    wire do_write = wr_en && !full; 
    wire do_read = rd_en && !empty; 

// WRITE side block
    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin // So when rstn = 0 (reset asserted)
            wr_ptr <= 0; // Non-blocking
        
        end else if (do_write) begin
            mem[wr_ptr] <= din;  // Store din into memory at the write pointer
            wr_ptr <= wr_ptr+1; // Move write pointer forward
        end
    end

// READ side block 
    always @(posedge clk or negedge rstn) begin 
        if (!rstn) begin 
            rd_ptr <= 0; 
            dout <= 0; 

        end else if (do_read) begin 
            dout <= mem[rd_ptr]; 
            rd_ptr <= rd_ptr+1; 
        end 
    end 

always @(posedge clk or negedge rstn) begin
    if (!rstn)
        count <= 0;
    else begin
        case ({do_write, do_read})
            2'b10: count <= count + 1; // Write only
            2'b01: count <= count - 1;  // Read only
            2'b11: count <= count; // Both       
            default: count <= count; // Neither  
        endcase
    end
end

assign full = (count == DEPTH); 
assign empty = (count ==0);


endmodule 