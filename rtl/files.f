# Synthesizable sources in compile order, relative to the repository root.
# Used by sim/run.sh and the FPGA scripts. A file with the same name in
# fpga/<tool>/rtl/ replaces the entry for that FPGA build.
rtl/configure.sv
rtl/pkg/constants.sv
rtl/pkg/functions.sv
rtl/pkg/wires.sv
rtl/core/alu.sv
rtl/core/agu.sv
rtl/core/bcu.sv
rtl/core/lsu.sv
rtl/core/csr_alu.sv
rtl/core/div.sv
rtl/core/mul.sv
rtl/core/predecoder.sv
rtl/core/postdecoder.sv
rtl/core/register.sv
rtl/core/csr.sv
rtl/core/compress.sv
rtl/core/buffer.sv
rtl/core/forwarding.sv
rtl/core/fetch_stage.sv
rtl/core/execute_stage.sv
rtl/soc/arbiter.sv
rtl/soc/bus.sv
rtl/soc/cdc.sv
rtl/soc/clint.sv
rtl/soc/tim.sv
rtl/core/cpu.sv
rtl/soc/rom.sv
rtl/soc/spi.sv
rtl/soc/uart_rx.sv
rtl/soc/uart_tx.sv
rtl/soc/soc.sv
