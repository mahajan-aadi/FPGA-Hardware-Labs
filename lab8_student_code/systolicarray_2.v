`timescale 1ns / 1ps

module systolicarray_2(
clk,
rst,
mi0,
mi1,
mo
    );

parameter size=8;
parameter decimal=4;

input clk,rst;


input[4*size-1:0] mi0;
input[4*size-1:0] mi1;
output[4*size-1:0] mo;

// Start of your code.
reg[size-1:0] umi1_1,umi1_2,umi1_3,umi1_4;
reg[size-1:0] umi2_1,umi2_2,umi2_3,umi2_4;
reg[size-1:0] uai_1,uai_2,uai_3,uai_4;
wire[size-1:0] uoutmi1;
wire[size-1:0] uoutmi2;
wire[size-1:0] uout_1,uout_2,uout_3,uout_4;
reg [size*3-1:0] a1,a2,b1,b2; 

// End of your code.
systolicarray_2_unit #(.size(size),.decimal(decimal)) ui_1(clk, rst,umi1_1,umi2_1,uai_1,uoutmi1,uoutmi2,uout_1);
systolicarray_2_unit #(.size(size),.decimal(decimal)) ui_2(clk, rst,umi1_2,umi2_2,uai_2,uoutmi1,uoutmi2,uout_2);
systolicarray_2_unit #(.size(size),.decimal(decimal)) ui_3(clk, rst,umi1_3,umi2_3,uai_3,uoutmi1,uoutmi2,uout_3);
systolicarray_2_unit #(.size(size),.decimal(decimal)) ui_4(clk, rst,umi1_4,umi2_4,uai_4,uoutmi1,uoutmi2,uout_4);

assign mo[1*size-1:0*size] =uout_4;
assign mo[2*size-1:1*size] =uout_1;
assign mo[3*size-1:2*size] =uout_3;
assign mo[4*size-1:3*size] =uout_2;

always@(posedge clk or negedge rst)begin
    if(~rst)begin
    // Start of your code.
        umi1_1  <= 0;
        umi1_2  <= 0;
        umi1_3  <= 0;
        umi1_4  <= 0;

        umi2_1  <= 0;
        umi2_2  <= 0;
        umi2_3  <= 0;
        umi2_4  <= 0;

        uai_1   <= 0;
        uai_2   <= 0;
        uai_3   <= 0;
        uai_4   <= 0;

        a1<={mi0[2*size-1:1*size],mi0[1*size-1:0*size]};
        a2<={mi0[4*size-1:3*size],mi0[3*size-1:2*size], 8'b0};
        b1<={mi1[3*size-1:2*size],mi1[1*size-1:0*size]};
        b2<={mi1[4*size-1:3*size],mi1[2*size-1:1*size], 8'b0};

    // End of your code.
    end
    else begin
    // Start of your code.
    
    umi1_4<=a1[7:0];
    umi1_3<=a2[7:0];
    umi2_4<=b1[7:0];
    umi2_1<=b2[7:0];
    
    umi2_3<=umi2_4;
    umi2_2<=umi2_1;
    
    umi1_1<=umi1_4;
    umi1_2<=umi1_3;
    
    uai_1<=uout_1;
    uai_2<=uout_2;
    uai_3<=uout_3;
    uai_4<=uout_4;
    
   a1<=a1>>size;
   a2<=a2>>size;
   b1<=b1>>size;
   b2<=b2>>size;
    // End of your code.
    end
end

    
endmodule
