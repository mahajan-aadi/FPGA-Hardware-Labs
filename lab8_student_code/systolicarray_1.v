`timescale 1ns / 1ps

module systolicarray_1(
clk,
rst,
mi0,
mi1,
mor
    );

parameter size=8;
parameter decimal=4;

input clk,rst;
input[4*size-1:0] mi0;
input[4*size-1:0] mi1;
output reg[4*size-1:0] mor;

wire[4*size-1:0] mo;

always@(posedge clk or negedge rst)begin
    if(~rst)begin
        mor<=0;
    end
    else begin
        mor<=mo;
    end
end

wire[size-1:0] umi1[7:0];
wire[size-1:0] umi2[7:0];
wire[size-1:0] uai[7:0];
wire[size-1:0] uoutmi1[7:0];
wire[size-1:0] uoutmi2[7:0];
wire[size-1:0] uout[7:0];

genvar gi;

generate
    for(gi=0;gi<8;gi=gi+1)begin : genu
        systolicarray_1_unit #(.size(size),.decimal(decimal)) ui(umi1[gi],umi2[gi],uai[gi],uoutmi1[gi],uoutmi2[gi],uout[gi]);
    end
endgenerate

// Start of your code.

assign umi1[0]=mi0[1*size-1:0*size];
assign umi1[1]=mi0[3*size-1:2*size];
assign umi1[2]=mi0[1*size-1:0*size];
assign umi1[3]=mi0[3*size-1:2*size];

assign umi1[4]=mi0[2*size-1:1*size];
assign umi1[5]=mi0[4*size-1:3*size];
assign umi1[6]=mi0[2*size-1:1*size];
assign umi1[7]=mi0[4*size-1:3*size];

assign umi2[0]=mi1[1*size-1:0*size];
assign umi2[1]=mi1[1*size-1:0*size];
assign umi2[2]=mi1[2*size-1:1*size];
assign umi2[3]=mi1[2*size-1:1*size];

assign umi2[4]=mi1[3*size-1:2*size];
assign umi2[5]=mi1[3*size-1:2*size];
assign umi2[6]=mi1[4*size-1:3*size];
assign umi2[7]=mi1[4*size-1:3*size];

assign uai[0]=0;
assign uai[1]=0;
assign uai[2]=0;
assign uai[3]=0;

assign uai[4]=uout[0];
assign uai[5]=uout[1];
assign uai[6]=uout[2];
assign uai[7]=uout[3];

assign mo[1*size-1:0*size]=uout[4];
assign mo[2*size-1:1*size]=uout[6];
assign mo[3*size-1:2*size]=uout[5];
assign mo[4*size-1:3*size]=uout[7];

always @(*) begin
    mor[1*size-1:0*size] = mo[1*size-1:0*size];
    mor[3*size-1:2*size] = mo[2*size-1:1*size];
    mor[2*size-1:1*size] = mo[3*size-1:2*size];
    mor[4*size-1:3*size] = mo[4*size-1:3*size];
end

// End of your code.

endmodule
