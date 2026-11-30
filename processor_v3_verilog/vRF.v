module VRF
(
    clock, vreg1, vreg2, vregw,
    vdataw, VRFWrite, vdata1, vdata2,
    vr0, vr1, vr2, vr3, reset
);

input clock;
input [1:0] vreg1, vreg2, vregw;
input [31:0] vdataw;
input VRFWrite;
input reset;
// ---------------- PORT declaration ---------------- //
output [31:0] vdata1, vdata2;
output [31:0] vr0, vr1, vr2, vr3;


// ---------------- Registers/Wires ---------------- //
reg [31:0] v0, v1, v2, v3;
reg [31:0] vdata1_tmp, vdata2_tmp;

always @(*)
begin
    case (vreg1)
        0: vdata1_tmp = v0;
        1: vdata1_tmp = v1;
        2: vdata1_tmp = v2;
        3: vdata1_tmp = v3;
        default: vdata1_tmp = 32'b0;
	endcase
	case (vreg2)
        0: vdata2_tmp = v0;
        1: vdata2_tmp = v1;
        2: vdata2_tmp = v2;
        3: vdata2_tmp = v3;
        default: vdata2_tmp = 32'b0;
	endcase
end

// Synchronous write and asynchronous reset
always @(posedge clock or posedge reset)
begin
    if (reset) begin
        v0 <= 0;
        v1 <= 0;
        v2 <= 0;
        v3 <= 0;
    end
    else begin
        if (VRFWrite) begin
            case (vregw)
                0: v0 <= vdataw;
                1: v1 <= vdataw;
                2: v2 <= vdataw;
                3: v3 <= vdataw;
            endcase
        end
    end
end

// Assign temporary values to the outputs
assign vdata1 = vdata1_tmp;
assign vdata2 = vdata2_tmp;

assign vr0 = v0;
assign vr1 = v1;
assign vr2 = v2;
assign vr3 = v3;

endmodule