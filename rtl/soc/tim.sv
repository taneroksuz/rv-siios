package tim_wires;
  timeunit 1ns;
  timeprecision 1ps;

  import configure::*;

  localparam TIM_WORDS = TIM_WIDTH * TIM_DEPTH;
  localparam TADDR     = $clog2(TIM_WORDS);

  typedef struct packed {
    logic [0:0]       en;
    logic [TADDR-1:0] addr;
    logic [3:0]       strb;
    logic [31:0]      data;
  } tim_ram_in_type;

  typedef struct packed {logic [31:0] data;} tim_ram_out_type;

  localparam tim_ram_in_type  init_tim_ram_in  = '{default: '0};
  localparam tim_ram_out_type init_tim_ram_out = '{default: '0};

endpackage

import configure::*;
import wishbone::*;
import tim_wires::*;

module tim_ram (
  input  logic            clock,
  input  tim_ram_in_type  tim_ram_in,
  output tim_ram_out_type tim_ram_out
);
  timeunit 1ns;
  timeprecision 1ps;

  logic [31:0] tim_ram[0:TIM_WORDS-1] = '{default: '0};

  always_ff @(posedge clock) begin
    if (tim_ram_in.en == 1) begin
      if (tim_ram_in.strb[0]) tim_ram[tim_ram_in.addr][7:0] <= tim_ram_in.data[7:0];
      if (tim_ram_in.strb[1]) tim_ram[tim_ram_in.addr][15:8] <= tim_ram_in.data[15:8];
      if (tim_ram_in.strb[2]) tim_ram[tim_ram_in.addr][23:16] <= tim_ram_in.data[23:16];
      if (tim_ram_in.strb[3]) tim_ram[tim_ram_in.addr][31:24] <= tim_ram_in.data[31:24];
      tim_ram_out.data <= tim_ram[tim_ram_in.addr];
    end
  end

endmodule

module tim_ctrl (
  input  logic            reset,
  input  logic            clock,
  input  tim_ram_out_type dvec_out,
  output tim_ram_in_type  dvec_in,
  input  wb_in_type       tim_in,
  output wb_out_type      tim_out
);
  timeunit 1ns;
  timeprecision 1ps;

  typedef struct packed {
    logic [TADDR-1:0] did;
    logic [31:0]      data;
    logic [3:0]       strb;
    logic [0:0]       valid;
  } front_type;

  parameter front_type init_reg = 0;

  front_type r, rin;
  front_type v;

  always_comb begin

    v = r;

    v.valid = 0;
    v.strb  = 0;

    if (tim_in.cyc == 1 && tim_in.stb == 1) begin
      v.valid = 1;
      v.strb  = tim_in.we ? tim_in.sel : 4'h0;
      v.data  = tim_in.dat;
      v.did   = tim_in.adr[(TADDR+1):2];
    end

    dvec_in = init_tim_ram_in;

    dvec_in.en   = v.valid;
    dvec_in.strb = v.strb;
    dvec_in.addr = v.did;
    dvec_in.data = v.data;

    rin = v;

    tim_out.dat   = dvec_out.data;
    tim_out.err   = 0;
    tim_out.stall = 0;
    tim_out.ack   = r.valid;

  end

  always_ff @(posedge clock) begin
    if (reset == 0) begin
      r <= init_reg;
    end
    else begin
      r <= rin;
    end
  end

endmodule

module tim (
  input  logic       reset,
  input  logic       clock,
  input  wb_in_type  tim_in,
  output wb_out_type tim_out
);
  timeunit 1ns;
  timeprecision 1ps;

  tim_ram_in_type  dvec_in;
  tim_ram_out_type dvec_out;

  tim_ram tim_ram_comp (
    .clock      (clock),
    .tim_ram_in (dvec_in),
    .tim_ram_out(dvec_out)
  );

  tim_ctrl tim_ctrl_comp (
    .reset   (reset),
    .clock   (clock),
    .dvec_out(dvec_out),
    .dvec_in (dvec_in),
    .tim_in  (tim_in),
    .tim_out (tim_out)
  );

endmodule
