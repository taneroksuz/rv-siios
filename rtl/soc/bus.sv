import wires::*;
import wishbone::*;
import memory_map::*;

module bus (
  input  logic        reset,
  input  logic        clock,
  input  mem_in_type  imemory_in,
  output mem_out_type imemory_out,
  input  mem_in_type  dmemory_in,
  output mem_out_type dmemory_out,
  input  mem_out_type tim0_out,
  input  mem_out_type tim1_out,
  output mem_in_type  tim0_in,
  output mem_in_type  tim1_in,
  output wb_in_type   wb_in,
  input  wb_out_type  wb_out
);
  timeunit 1ns;
  timeprecision 1ps;

  mem_in_type  ibridge_in;
  mem_in_type  dbridge_in;
  mem_out_type ibridge_out;
  mem_out_type dbridge_out;
  mem_in_type  memory_in;
  mem_out_type memory_out;

  logic tim_hit_i;
  logic tim_hit_d;

  always_comb begin

    tim_hit_i = ~|(TIM_BASE ^ (imemory_in.mem_addr & TIM_MASK));
    tim_hit_d = ~|(TIM_BASE ^ (dmemory_in.mem_addr & TIM_MASK));

    tim0_in    = init_mem_in;
    tim1_in    = init_mem_in;
    ibridge_in = init_mem_in;
    dbridge_in = init_mem_in;

    if (imemory_in.mem_valid & tim_hit_i) begin
      tim0_in          = imemory_in;
      tim0_in.mem_addr = imemory_in.mem_addr & ~TIM_MASK;
    end
    else if (imemory_in.mem_valid) begin
      ibridge_in = imemory_in;
    end

    if (dmemory_in.mem_valid & tim_hit_d) begin
      tim1_in          = dmemory_in;
      tim1_in.mem_addr = dmemory_in.mem_addr & ~TIM_MASK;
    end
    else if (dmemory_in.mem_valid) begin
      dbridge_in = dmemory_in;
    end

    imemory_out = tim0_out.mem_ready ? tim0_out : ibridge_out;
    dmemory_out = tim1_out.mem_ready ? tim1_out : dbridge_out;

  end

  arbiter arbiter_comp (
    .reset   (reset),
    .clock   (clock),
    .imem_in (ibridge_in),
    .imem_out(ibridge_out),
    .dmem_in (dbridge_in),
    .dmem_out(dbridge_out),
    .mem_in  (memory_in),
    .mem_out (memory_out)
  );

  wb_master wb_master_comp (
    .reset  (reset),
    .clock  (clock),
    .mem_in (memory_in),
    .mem_out(memory_out),
    .wb_in  (wb_in),
    .wb_out (wb_out)
  );

endmodule
