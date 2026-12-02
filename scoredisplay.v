
// https://en.wikipedia.org/wiki/Double_dabble
// Inspired from this as well: https://medium.com/@ahe24mobile/binary-to-bcd-conversion-in-verilog-a-beginners-guide-to-the-double-dabble-algorithm-42260acf5c51

module score_display(score, HEX0, HEX1, HEX2, HEX3, HEX4, HEX5);
    input  [31:0] score;
    output [6:0]  HEX0, HEX1, HEX2, HEX3, HEX4, HEX5;

    reg [19:0] s;
    wire [3:0] ones, tens, hundreds, thousands, ten_thousands, hundred_thousands;

    // we only have 6 hex displays so max output score is 999,999
    always @(*) 
    begin
       if (score > 32'd999999)
            s = 20'd999999;
        else 
            s = score[19:0]; // 999,999 requires 20 bits
    end

   doubledabble D0(s, ones, tens, hundreds, thousands, ten_thousands, hundred_thousands);
   HEXDisplay H0(ones, HEX0);
   HEXDisplay H1(tens, HEX1);
   HEXDisplay H2(hundreds, HEX2);
   HEXDisplay H3(thousands, HEX3);
   HEXDisplay H4(ten_thousands, HEX4);
   HEXDisplay H5(hundred_thousands, HEX5);

endmodule

// 7-segment decoder for digits 0-9 (active-low outputs)
module HEXDisplay (d, h);
    input  [3:0] d;
    output [6:0] h;
    wire   [6:0] hex;
 
    assign hex[0] = (d[2] & d[0]) | d[3] | d[1] | (~d[2] & ~d[0]);
    assign hex[1] = ~d[2] | (d[1] & d[0]) | (~d[1] & ~d[0]);
    assign hex[2] = d[2] | d[0] | ~d[1];
    assign hex[3] = (~d[2] & ~d[0]) | (~d[2] & d[1]) | (d[1] & ~d[0]) | (d[2] & ~d[1] & d[0]);
    assign hex[4] = (~d[2] & ~d[0]) | (d[1] & ~d[0]);
    assign hex[5] = d[3] | (~d[1] & ~d[0]) | (d[2] & ~d[1]) | (d[2] & ~d[0]);
    assign hex[6] = d[3] | (d[1] & ~d[0]) | (d[2] & ~d[1]) | (~d[2] & d[1]);
 
    assign h = ~hex;   // invert for active-low displays
endmodule

module doubledabble(s, ones, tens, hundreds, thousands, ten_thousands, hundred_thousands);
    input [19:0] s; 
    output reg [3:0] ones;
    output reg [3:0] tens;
    output reg [3:0] hundreds;
    output reg [3:0] thousands;
    output reg [3:0] ten_thousands;
    output reg [3:0] hundred_thousands;

    integer i; 

    always @(*)
    begin 
        hundred_thousands = 4'd0;
        ten_thousands = 4'd0;
        thousands = 4'd0;
        hundreds = 4'd0;
        tens = 4'd0;
        ones = 4'd0;

        for(i = 19; i >= 0; i = i - 1)
        begin
            if(hundred_thousands >= 5) hundred_thousands = hundred_thousands + 3;
            if(ten_thousands >= 5) ten_thousands = ten_thousands + 3;
            if(thousands >= 5) thousands = thousands + 3;
            if(hundreds >= 5) hundreds = hundreds + 3;
            if(tens >= 5) tens = tens + 3;
            if(ones >= 5) ones = ones + 3;

            // Shift everything left by one bit
            hundred_thousands    = hundred_thousands << 1;
            hundred_thousands[0] = ten_thousands[3];
            ten_thousands        = ten_thousands << 1;
            ten_thousands[0]     = thousands[3];
            thousands            = thousands << 1; 
            thousands[0]         = hundreds[3];
            hundreds             = hundreds << 1;
            hundreds[0]          = tens[3];
            tens                 = tens << 1;
            tens[0]              = ones[3];
            ones                 = ones << 1;
            ones[0]              = s[i];
        end
    end
endmodule
