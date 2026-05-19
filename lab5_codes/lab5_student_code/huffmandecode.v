`timescale 1ns / 1ps

module huffmandecode(
clk,
rst,
code,
hufftable,
huffsymbol,
data,
length,
finish
    );
input clk,rst;
input[15:0] code;
input[8*16-1:0] hufftable;
input[8*256-1:0] huffsymbol;
output reg[7:0] data;
output reg[7:0] length;
output reg finish;

reg[7:0] count;

reg[15:0] UB;
reg[15:0] SC;
reg[15:0] prefix;
reg[15:0] curr_code_len;
reg[15:0] num_codes;
reg[15:0] index;
reg [15:0] shifted_code;
reg [15:0] mask;

always@(posedge clk or negedge rst)begin
    if(~rst)begin
    // Start of your code ====================================
        count <= 0;
        finish <= 0;
        data <= 0;
        length <= 0;
        UB <= 0;
        SC <= 0;
        prefix <= 0;
        curr_code_len <= 0;
        num_codes <= 0;
        index <= 0;
        shifted_code <= 0;
        mask <= 0;        
    // End of your code ======================================

    end
    else if(finish==0)begin
	if(count<=15)begin
    	// Start of your code ====================================
        curr_code_len=count+1;
        num_codes=hufftable[count*8+:8];
        
        shifted_code = code >> (15 - count);
        mask = (1 << (count + 1)) - 1;
        prefix = shifted_code & mask;


        if (prefix >= UB && prefix < UB + num_codes) begin
            index = SC + (prefix - UB);
            data <= huffsymbol[8*index +: 8];
            length <= curr_code_len;
            finish <= 1;
        end
        else begin
            // Update UB and SC for next length
            SC <= SC + num_codes;
            UB <= (UB + num_codes) << 1;
            count <= count + 1;
        end 

	end
        else begin
            length<=0;
            finish<=1;
            data<='hff;
        end   
    end
end

endmodule
