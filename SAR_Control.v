`timescale 1ps/1ps

module SAR_Control(
    input wire clk,
    input wire reset,
    input wire soc, 
    input wire comp_out,
    output reg [3:0] dac_code,
    //output [3:0] result //Less messier by keeping dac_code only
    output reg eoc
);

//FSM STATES
parameter 
IDLE = 3'd0,
WAIT = 3'd1,
SET_D3 = 3'd2, 
SET_D2 = 3'd3,
SET_D1 = 3'd4,
SET_D0 = 3'd5;

reg [2:0] state, next;
reg [1:0] bit_index;

//HOW State switching happens
always@(*) begin
    case(state):
        IDLE : next = (soc)? SET_D3 : IDLE;

        SET_D3 : next = WAIT;
        SET_D2 : next = WAIT;
        SET_D1 : next = WAIT;
        SET_D0 : next = WAIT; 

        WAIT : begin
            case(bit_index):
                2'd3 : next = SET_D2;
                2'd2 : next = SET_D1;
                2'd1 : next = SET_D0;
                2'd0 : next = IDLE;
            endcase
        end

        default : next = IDLE;

    endcase

end

//WHEN FSM State switching + SAR Control logic
always@(posedge clk or posedge reset) begin
    if(reset) begin
        state <= IDLE;
        dac_code <= 4'b0000;
        eoc <= 1'b0;
        bit_index <= 2'd3;      //We start from MSB every time
    end
    else begin
        state <= next;
        eoc <= 1'b0; //

        case(state):
            IDLE : begin
                if(soc) begin
                    dac_code <= 4'b1000;
                    //bit_index <= 2'd3;
                end
            end

            SET_D3 : begin
                //dac_code became 1000 default in IDLE with soc
            end

            SET_D2 : begin
                dac_code[2] <= 1'b1;
                bit_index <= 2'd2;
            end

            SET_D1 : begin
                dac_code[1] <= 1'b1;
                bit_index <= 2'd1;
            end

            SET_D0 : begin
                dac_code[0] <= 1'b1;
                bit_index <= 2'd0;
            end

            WAIT : begin
                if(comp_out == 1'b0)
                    dac_code[bit_index] = 1'b0; //if comp had said 0 for [bit_index-1], 
                                                //then put 0. Else, 1 assigned by default (retained). 

                if(bit_index == 1'b0)           //End; dac_code now represents the Voltage equivalent!
                    eoc <= 1'b1;
            end
        endcase
    end
end

        
endmodule