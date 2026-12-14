import configure::*;
import wires::*;

module mul #(
  parameter MUL_PERFORMANCE = 1
) (
  input  logic        reset,
  input  logic        clock,
  input  mul_in_type  mul_in,
  output mul_out_type mul_out
);
  timeunit 1ns;
  timeprecision 1ps;

  logic [0:0] high;

  assign high = mul_in.op.mulh | mul_in.op.mulhsu | mul_in.op.mulhu;

  generate

    if (MUL_PERFORMANCE == 0) begin

      mul_reg_type r, rin;
      mul_reg_type v;

      logic [ 0:0] op1_neg;
      logic [ 0:0] op2_neg;
      logic [31:0] op1;
      logic [ 0:0] last;
      logic [63:0] addend1;
      logic [31:0] addend2;
      logic [63:0] sum;

      always_comb begin

        v = r;

        op1_neg = (mul_in.op.muls | mul_in.op.mulh | mul_in.op.mulhsu) & mul_in.rdata1[31];
        op2_neg = (mul_in.op.muls | mul_in.op.mulh) & mul_in.rdata2[31];
        op1     = (mul_in.rdata1 ^ {32{op1_neg}}) + {31'b0, op1_neg};

        last    = r.counter == 33;
        addend1 = (last == 1) ? r.result ^ {64{r.negativ}} : {r.result[62:0], 1'b0};
        addend2 = r.op2 & {32{~last & r.result[63]}};
        sum     = addend1 + {32'b0, addend2} + {63'b0, last & r.negativ};

        mul_out.result = 0;
        mul_out.ready  = 0;

        case (r.counter)
          0: begin
            v.op2     = (mul_in.rdata2 ^ {32{op2_neg}}) + {31'b0, op2_neg};
            v.negativ = op1_neg ^ op2_neg;
            v.high    = high;
            v.counter = 0;
            for (int i = 31; i >= 0; i = i - 1) begin
              if (op1[i] == 1) begin
                break;
              end
              v.counter = v.counter + 6'h1;
            end
            v.result  = {op1 << v.counter[4:0], 32'b0};
            v.counter = v.counter + 6'h1;
            if (mul_in.enable == 0) begin
              v.counter = 0;
            end
          end
          33: begin
            v.counter      = 0;
            mul_out.result = (r.high == 1) ? sum[63:32] : sum[31:0];
            mul_out.ready  = 1;
          end
          default: begin
            v.result  = sum;
            v.counter = r.counter + 6'h1;
          end
        endcase

        rin = v;

      end

      always_ff @(posedge clock) begin
        if (reset == 0) begin
          r <= init_mul_reg;
        end
        else begin
          r <= rin;
        end

      end

    end
    else if (MUL_PERFORMANCE == 1) begin

      logic signed [32:0] op1;
      logic signed [32:0] op2;

      logic signed [65:0] result;

      always_comb begin

        op1 = {(mul_in.op.mulh | mul_in.op.mulhsu) & mul_in.rdata1[31], mul_in.rdata1};
        op2 = {mul_in.op.mulh & mul_in.rdata2[31], mul_in.rdata2};

        result = op1 * op2;

        mul_out.result = ({32{mul_in.op.muls}} & result[31:0]) | ({32{high}} & result[63:32]);
        mul_out.ready  = mul_in.enable;

      end

    end

  endgenerate

endmodule
