`timescale 1ns / 1ps

module IIR_fold(
clk,
rst,
a,b,c,d,
x,
y
);

input clk,rst;
input[7:0] a,b,c,d;
input[7:0] x;
output[7:0] y;

/*************** Your code here ***************/

// Internal varibales
reg [7:0] x_delay_1, y_delay_1, y_delay_2, x_temp;
reg [7:0] sum; 
reg [1:0] counter;
reg [7:0] mul_a, mul_b;
reg [7:0] out0, out1, out2, out3, out4;
wire [7:0] mul_out;

assign y=out4;

// Instantiate one multiplier
multiply #(.width(8), .decimal(4)) m0 (mul_a, mul_b, mul_out);

// Main loop
always @ (posedge clk or negedge rst)
begin
    $display("counter=%d at time%d",&counter, $time );
    // Reset
    if (~rst)
    begin
        counter<=0;
        sum<=0;
        x_delay_1<=0;
        y_delay_1<=0;
        y_delay_2<=0;
        x_temp<=0;
        mul_a<=0;
        mul_b<=0;
        out0<=0;
        out1<=0;
        out2<=0;
        out3<=0;
        out4<=0;
    end
    // Calculation
    else 
    begin
        case (counter)
            2'd0: begin
                $display("case 0 and sum=%d",sum);
                mul_a=a;
                mul_b=x;
                
//                out0=mul_out;
//                sum=out0; 
             sum=mul_out;                
                x_temp=x;           
                counter=2'd1;
                
                                y_delay_2=y_delay_1;
                y_delay_1=y;
                
                $display("case 0 and mul_a=%d, mul_b=%d, mul_out=%d, sum=%d",mul_a, mul_b, mul_out, sum);
            end
            2'd1: begin
                mul_a=b;
                mul_b=x_delay_1;
//                out1=mul_out;
//                sum=out1+sum;
                sum=sum+mul_out;
//                y_delay_2=y_delay_1;
//                y_delay_2=y_delay_1;
//                y_delay_1=y;
                counter=2'd2;
                                $display("case 1 and mul_a=%d, mul_b=%d, mul_out=%d, sum=%d",mul_a, mul_b, mul_out, sum);

            end
            2'd2: begin
                mul_a=c;
                mul_b=y_delay_1;
//                out2=mul_out;
//                sum=out2+sum;
                sum=sum+mul_out;
                counter=2'd3;
                            $display("case 2 and mul_a=%d, mul_b=%d, mul_out=%d, sum=%d",mul_a, mul_b, mul_out, sum);

            end
            2'd3: begin
            
                mul_a=d;
                mul_b=y_delay_2;
//                out3=mul_out;
//                sum=out3+sum;
                sum=sum+mul_out;
                out4=sum;
                x_delay_1=x_temp;
                //y_delay_2=y_delay_1;
                //y_delay_1=y;
                counter=2'd0;
                $display("case 3 and mul_a=%d, mul_b=%d, mul_out=%d, sum=%d",mul_a, mul_b, mul_out, sum);
            end
        endcase
    end
end

/********************* Done *********************/

endmodule
