`timescale 1ns / 1ps

module butterfly_time(
Fer,	// Real part of the even input.
Fei,	// Imag part of the even input.
For,	// Real part of the odd input.
Foi,	// Imag part of the odd input.
Wr,		// Real part of the weight input.
Wi,		// Imag part of the weight input.
o0r,	// Real part of output 0.
o0i,	// Imag part of output 0.
o1r,	// Real part of output 1.
o1i		// Imag part of output 1.
    );

parameter width=8;
parameter decimal=4;

input[width-1:0] Fer,Fei,For,Foi,Wr,Wi;
output[width-1:0] o0r,o0i,o1r,o1i;

wire[7:0] m0,m1,m2,m3,mr,mi;
// multiplication of complex numbers: m = Fo*W 
multiply #(.width(width),.decimal(decimal)) mp0(For,Wr,m0);
multiply #(.width(width),.decimal(decimal)) mp1(For,Wi,m1);
multiply #(.width(width),.decimal(decimal)) mp2(Foi,Wr,m2);
multiply #(.width(width),.decimal(decimal)) mp3(Foi,Wi,m3);

assign mr=m0-m3;
assign mi=m1+m2;

assign o0r=Fer+mr;
assign o0i=Fei+mi;

assign o1r=Fer-mr;
assign o1i=Fei-mi;

endmodule


module butterfly_freq(
f0r,	// Real part of input 0.
f0i,	// Imag part of input 0.
f1r,	// Real part of input 1.
f1i,	// Imag part of input 1.
Wr,		// Real part of the weight input.
Wi,		// Imag part of the weight input.
o0r,	// Real part of output 0.
o0i,	// Imag part of output 0.
o1r,	// Real part of output 1.
o1i		// Imag part of output 1.
    );

parameter width=8;
parameter decimal=4;

input[width-1:0] f0r,f0i,f1r,f1i,Wr,Wi;
output[width-1:0] o0r,o0i,o1r,o1i;

// Start of your code


wire[7:0] m0,m1,m2,m3,mr,mi, o1r_,o1i_;
// multiplication of complex numbers: m = Fo*W 

assign o0r=f1r+f0r;
assign o0i=f1i+f0i;

assign o1r_=f0r-f1r;
assign o1i_=f0i-f1i;

multiply #(.width(width),.decimal(decimal)) mp0(o1r_,Wr,m0);
multiply #(.width(width),.decimal(decimal)) mp1(o1r_,Wi,m1);
multiply #(.width(width),.decimal(decimal)) mp2(o1i_,Wr,m2);
multiply #(.width(width),.decimal(decimal)) mp3(o1i_,Wi,m3);

assign o1r=m0-m3;
assign o1i=m1+m2;

// End of your code

endmodule

module multiply_2(a, b, c);

    parameter width = 8;
    parameter decimal = 4;

    // The 'signed' keyword is the critical fix.
    input signed [width-1:0] a, b;
    output signed [width-1:0] c;

    // The full product needs 2*width bits to prevent overflow.
    wire signed [2*width-1:0] product_full;

    // This performs a proper SIGNED multiplication.
    assign product_full = a * b;

    // This correctly scales the result back down by right-shifting
    // by the number of decimal bits. '>>>' is an arithmetic shift.
    assign c = product_full >>> decimal;

endmodule
