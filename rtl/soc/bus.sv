import wires::*;
import wishbone::*;

module bus (
  input  logic        reset,
  input  logic        clock,
  input  mem_in_type  imemory_in,
  output mem_out_type imemory_out,
  input  mem_in_type  dmemory_in,
  output mem_out_type dmemory_out,
  output wb_in_type   wb_in,
  input  wb_out_type  wb_out
);
  timeunit 1ns;
  timeprecision 1ps;

  mem_in_type  memory_in;
  mem_out_type memory_out;

  arbiter arbiter_comp (
    .reset   (reset),
    .clock   (clock),
    .imem_in (imemory_in),
    .imem_out(imemory_out),
    .dmem_in (dmemory_in),
    .dmem_out(dmemory_out),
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
