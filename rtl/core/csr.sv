import constants::*;
import wires::*;
import memory_map::*;

module csr (
  input  logic               reset,
  input  logic               clock,
  input  csr_in_type         csr_in,
  output csr_out_type        csr_out,
  input  logic        [ 0:0] meip,
  input  logic        [ 0:0] msip,
  input  logic        [ 0:0] mtip,
  input  logic        [63:0] mtime,
  input  logic        [ 0:0] haltreq
);
  timeunit 1ns;
  timeprecision 1ps;

  csr_machine_reg_type csr_machine_reg;

  logic [1:0] mode = m_mode;

  logic [0:0] exception = 0;
  logic [0:0] interrupt = 0;
  logic [7:0] cause = 0;
  logic [0:0] mret = 0;

  logic [63:0] incr;

  logic [0:0] pending;

  logic [ 0:0] dmode = 0;
  logic [ 1:0] dtrap = 0;
  logic [ 0:0] dret = 0;
  logic [ 0:0] ebreakm = 0;
  logic [ 0:0] ebreaku = 0;
  logic [ 0:0] step = 0;
  logic [ 2:0] dcause = 0;
  logic [ 1:0] prv = m_mode;
  logic [31:0] dpc = 0;
  logic [31:0] dscratch0 = 0;
  logic [31:0] dscratch1 = 0;

  logic [0:0] halt;
  logic [0:0] single;
  logic [0:0] ebreak;

  always_comb begin
    if (csr_in.valid == 1) begin
      incr = 1;
    end
    else begin
      incr = 0;
    end
  end

  always_comb begin
    pending = csr_machine_reg.mstatus.mie & csr_in.interruptible & ~dmode & ~step &
        ((csr_machine_reg.mie.meie & csr_machine_reg.mip.meip) | (csr_machine_reg.mie.mtie & csr_machine_reg.mip.mtip) |
         (csr_machine_reg.mie.msie & csr_machine_reg.mip.msip));
    halt = haltreq & ~dmode & csr_in.interruptible;
    single = step & ~dmode & csr_in.retire;
    ebreak = (csr_in.ecause == except_breakpoint) & (mode == m_mode ? ebreakm : ebreaku);
  end

  always_comb begin
    if (csr_in.crden == 1) begin
      case (csr_in.craddr)
        csr_misa: csr_out.crdata = 32'h40001104;
        csr_mvendorid: csr_out.crdata = 32'h00000000;
        csr_marchid: csr_out.crdata = 32'h00000000;
        csr_mimpid: csr_out.crdata = 32'h00000000;
        csr_mhartid: csr_out.crdata = 32'h00000000;
        csr_mstatus:
        csr_out.crdata = {
          csr_machine_reg.mstatus.sd,
          8'h0,
          csr_machine_reg.mstatus.tsr,
          csr_machine_reg.mstatus.tw,
          csr_machine_reg.mstatus.tvm,
          csr_machine_reg.mstatus.mxr,
          csr_machine_reg.mstatus.summ,
          csr_machine_reg.mstatus.mprv,
          csr_machine_reg.mstatus.xs,
          csr_machine_reg.mstatus.fs,
          csr_machine_reg.mstatus.mpp,
          2'h0,
          csr_machine_reg.mstatus.spp,
          csr_machine_reg.mstatus.mpie,
          1'h0,
          csr_machine_reg.mstatus.spie,
          csr_machine_reg.mstatus.upie,
          csr_machine_reg.mstatus.mie,
          1'h0,
          csr_machine_reg.mstatus.sie,
          csr_machine_reg.mstatus.uie
        };
        csr_mie:
        csr_out.crdata = {
          20'h0,
          csr_machine_reg.mie.meie,
          1'h0,
          csr_machine_reg.mie.seie,
          csr_machine_reg.mie.ueie,
          csr_machine_reg.mie.mtie,
          1'h0,
          csr_machine_reg.mie.stie,
          csr_machine_reg.mie.utie,
          csr_machine_reg.mie.msie,
          1'h0,
          csr_machine_reg.mie.ssie,
          csr_machine_reg.mie.usie
        };
        csr_mtvec: csr_out.crdata = csr_machine_reg.mtvec;
        csr_mscratch: csr_out.crdata = csr_machine_reg.mscratch;
        csr_mepc: csr_out.crdata = csr_machine_reg.mepc;
        csr_mcause: csr_out.crdata = csr_machine_reg.mcause;
        csr_mtval: csr_out.crdata = csr_machine_reg.mtval;
        csr_mip:
        csr_out.crdata = {
          20'h0,
          csr_machine_reg.mip.meip,
          1'h0,
          csr_machine_reg.mip.seip,
          csr_machine_reg.mip.ueip,
          csr_machine_reg.mip.mtip,
          1'h0,
          csr_machine_reg.mip.stip,
          csr_machine_reg.mip.utip,
          csr_machine_reg.mip.msip,
          1'h0,
          csr_machine_reg.mip.ssip,
          csr_machine_reg.mip.usip
        };
        csr_mcycle: csr_out.crdata = csr_machine_reg.mcycle[31:0];
        csr_mcycleh: csr_out.crdata = csr_machine_reg.mcycle[63:32];
        csr_minstret: csr_out.crdata = csr_machine_reg.minstret[31:0];
        csr_minstreth: csr_out.crdata = csr_machine_reg.minstret[63:32];
        csr_mcounteren: csr_out.crdata = csr_machine_reg.mcounteren;
        csr_mcountinhibit: csr_out.crdata = csr_machine_reg.mcountinhibit;
        csr_pmpcfg0: csr_out.crdata = csr_machine_reg.pmpcfg[0];
        csr_pmpcfg1: csr_out.crdata = csr_machine_reg.pmpcfg[1];
        csr_pmpcfg2: csr_out.crdata = csr_machine_reg.pmpcfg[2];
        csr_pmpcfg3: csr_out.crdata = csr_machine_reg.pmpcfg[3];
        csr_pmpaddr0: csr_out.crdata = csr_machine_reg.pmpaddr[0];
        csr_pmpaddr1: csr_out.crdata = csr_machine_reg.pmpaddr[1];
        csr_pmpaddr2: csr_out.crdata = csr_machine_reg.pmpaddr[2];
        csr_pmpaddr3: csr_out.crdata = csr_machine_reg.pmpaddr[3];
        csr_pmpaddr4: csr_out.crdata = csr_machine_reg.pmpaddr[4];
        csr_pmpaddr5: csr_out.crdata = csr_machine_reg.pmpaddr[5];
        csr_pmpaddr6: csr_out.crdata = csr_machine_reg.pmpaddr[6];
        csr_pmpaddr7: csr_out.crdata = csr_machine_reg.pmpaddr[7];
        csr_pmpaddr8: csr_out.crdata = csr_machine_reg.pmpaddr[8];
        csr_pmpaddr9: csr_out.crdata = csr_machine_reg.pmpaddr[9];
        csr_pmpaddr10: csr_out.crdata = csr_machine_reg.pmpaddr[10];
        csr_pmpaddr11: csr_out.crdata = csr_machine_reg.pmpaddr[11];
        csr_pmpaddr12: csr_out.crdata = csr_machine_reg.pmpaddr[12];
        csr_pmpaddr13: csr_out.crdata = csr_machine_reg.pmpaddr[13];
        csr_pmpaddr14: csr_out.crdata = csr_machine_reg.pmpaddr[14];
        csr_pmpaddr15: csr_out.crdata = csr_machine_reg.pmpaddr[15];
        csr_dcsr: csr_out.crdata = {4'd4, 12'b0, ebreakm, 2'b0, ebreaku, 3'b0, dcause, 3'b0, step, prv};
        csr_dpc: csr_out.crdata = dpc;
        csr_dscratch0: csr_out.crdata = dscratch0;
        csr_dscratch1: csr_out.crdata = dscratch1;
        default: csr_out.crdata = 0;
      endcase
    end
    else begin
      csr_out.crdata = 0;
    end

    csr_out.trap     = exception | interrupt;
    csr_out.mret     = mret;
    csr_out.mode     = mode;
    csr_out.minstret = csr_machine_reg.minstret;
    csr_out.mepc     = dret ? dpc : csr_machine_reg.mepc;
    csr_out.dmode    = dmode;
    csr_out.step     = step & ~dmode;
    if (dtrap != 0) begin
      csr_out.mtvec = dtrap == 1 ? DEBUG_HALT : DEBUG_EXCEPTION;
    end
    else if (csr_machine_reg.mtvec[1:0] == 1 && csr_machine_reg.mcause[31] == 1) begin
      csr_out.mtvec = {(csr_machine_reg.mtvec[31:2] + {26'b0, csr_machine_reg.mcause[3:0]}), 2'b0};
    end
    else begin
      csr_out.mtvec = {csr_machine_reg.mtvec[31:2], 2'b0};
    end

  end

  always_ff @(posedge clock) begin

    if (reset == 0) begin
      csr_machine_reg <= init_csr_machine_reg;
      mode            <= m_mode;
      exception       <= 0;
      interrupt       <= 0;
      cause           <= 0;
      mret            <= 0;
      dmode           <= 0;
      dtrap           <= 0;
      dret            <= 0;
      ebreakm         <= 0;
      ebreaku         <= 0;
      step            <= 0;
      dcause          <= 0;
      prv             <= m_mode;
      dpc             <= 0;
      dscratch0       <= 0;
      dscratch1       <= 0;
    end
    else begin
      if (csr_in.cwren == 1) begin
        case (csr_in.cwaddr)
          csr_mstatus: begin
            csr_machine_reg.mstatus.sd   <= csr_in.cwdata[31];
            csr_machine_reg.mstatus.tsr  <= csr_in.cwdata[22];
            csr_machine_reg.mstatus.tw   <= csr_in.cwdata[21];
            csr_machine_reg.mstatus.tvm  <= csr_in.cwdata[20];
            csr_machine_reg.mstatus.mxr  <= csr_in.cwdata[19];
            csr_machine_reg.mstatus.summ <= csr_in.cwdata[18];
            csr_machine_reg.mstatus.mprv <= csr_in.cwdata[17];
            csr_machine_reg.mstatus.xs   <= csr_in.cwdata[16:15];
            csr_machine_reg.mstatus.fs   <= csr_in.cwdata[14:13];
            if (csr_in.cwdata[12:11] == m_mode || csr_in.cwdata[12:11] == u_mode) begin
              csr_machine_reg.mstatus.mpp <= csr_in.cwdata[12:11];
            end
            csr_machine_reg.mstatus.spp  <= csr_in.cwdata[8];
            csr_machine_reg.mstatus.mpie <= csr_in.cwdata[7];
            csr_machine_reg.mstatus.spie <= csr_in.cwdata[5];
            csr_machine_reg.mstatus.upie <= csr_in.cwdata[4];
            csr_machine_reg.mstatus.mie  <= csr_in.cwdata[3];
            csr_machine_reg.mstatus.sie  <= csr_in.cwdata[1];
            csr_machine_reg.mstatus.uie  <= csr_in.cwdata[0];
          end
          csr_mtvec:         csr_machine_reg.mtvec <= csr_in.cwdata;
          csr_mscratch:      csr_machine_reg.mscratch <= csr_in.cwdata;
          csr_mepc:          csr_machine_reg.mepc <= csr_in.cwdata;
          csr_mcause:        csr_machine_reg.mcause <= csr_in.cwdata;
          csr_mtval:         csr_machine_reg.mtval <= csr_in.cwdata;
          csr_mie: begin
            csr_machine_reg.mie.meie <= csr_in.cwdata[11];
            csr_machine_reg.mie.seie <= csr_in.cwdata[9];
            csr_machine_reg.mie.ueie <= csr_in.cwdata[8];
            csr_machine_reg.mie.mtie <= csr_in.cwdata[7];
            csr_machine_reg.mie.stie <= csr_in.cwdata[5];
            csr_machine_reg.mie.utie <= csr_in.cwdata[4];
            csr_machine_reg.mie.msie <= csr_in.cwdata[3];
            csr_machine_reg.mie.ssie <= csr_in.cwdata[1];
            csr_machine_reg.mie.usie <= csr_in.cwdata[0];
          end
          csr_mip: begin
            csr_machine_reg.mip.seip <= csr_in.cwdata[9];
            csr_machine_reg.mip.ueip <= csr_in.cwdata[8];
            csr_machine_reg.mip.stip <= csr_in.cwdata[5];
            csr_machine_reg.mip.utip <= csr_in.cwdata[4];
            csr_machine_reg.mip.ssip <= csr_in.cwdata[1];
            csr_machine_reg.mip.usip <= csr_in.cwdata[0];
          end
          csr_mcycle:        csr_machine_reg.mcycle[31:0] <= csr_in.cwdata;
          csr_mcycleh:       csr_machine_reg.mcycle[63:32] <= csr_in.cwdata;
          csr_minstret:      csr_machine_reg.minstret[31:0] <= csr_in.cwdata;
          csr_minstreth:     csr_machine_reg.minstret[63:32] <= csr_in.cwdata;
          csr_mcounteren:    csr_machine_reg.mcounteren <= csr_in.cwdata;
          csr_mcountinhibit: csr_machine_reg.mcountinhibit <= csr_in.cwdata;
          csr_pmpcfg0:       csr_machine_reg.pmpcfg[0] <= csr_in.cwdata;
          csr_pmpcfg1:       csr_machine_reg.pmpcfg[1] <= csr_in.cwdata;
          csr_pmpcfg2:       csr_machine_reg.pmpcfg[2] <= csr_in.cwdata;
          csr_pmpcfg3:       csr_machine_reg.pmpcfg[3] <= csr_in.cwdata;
          csr_pmpaddr0:      csr_machine_reg.pmpaddr[0] <= csr_in.cwdata;
          csr_pmpaddr1:      csr_machine_reg.pmpaddr[1] <= csr_in.cwdata;
          csr_pmpaddr2:      csr_machine_reg.pmpaddr[2] <= csr_in.cwdata;
          csr_pmpaddr3:      csr_machine_reg.pmpaddr[3] <= csr_in.cwdata;
          csr_pmpaddr4:      csr_machine_reg.pmpaddr[4] <= csr_in.cwdata;
          csr_pmpaddr5:      csr_machine_reg.pmpaddr[5] <= csr_in.cwdata;
          csr_pmpaddr6:      csr_machine_reg.pmpaddr[6] <= csr_in.cwdata;
          csr_pmpaddr7:      csr_machine_reg.pmpaddr[7] <= csr_in.cwdata;
          csr_pmpaddr8:      csr_machine_reg.pmpaddr[8] <= csr_in.cwdata;
          csr_pmpaddr9:      csr_machine_reg.pmpaddr[9] <= csr_in.cwdata;
          csr_pmpaddr10:     csr_machine_reg.pmpaddr[10] <= csr_in.cwdata;
          csr_pmpaddr11:     csr_machine_reg.pmpaddr[11] <= csr_in.cwdata;
          csr_pmpaddr12:     csr_machine_reg.pmpaddr[12] <= csr_in.cwdata;
          csr_pmpaddr13:     csr_machine_reg.pmpaddr[13] <= csr_in.cwdata;
          csr_pmpaddr14:     csr_machine_reg.pmpaddr[14] <= csr_in.cwdata;
          csr_pmpaddr15:     csr_machine_reg.pmpaddr[15] <= csr_in.cwdata;
          csr_dcsr: begin
            ebreakm <= csr_in.cwdata[15];
            ebreaku <= csr_in.cwdata[12];
            step    <= csr_in.cwdata[2];
            if (csr_in.cwdata[1:0] == m_mode || csr_in.cwdata[1:0] == u_mode) begin
              prv <= csr_in.cwdata[1:0];
            end
          end
          csr_dpc:           dpc <= {csr_in.cwdata[31:1], 1'b0};
          csr_dscratch0:     dscratch0 <= csr_in.cwdata;
          csr_dscratch1:     dscratch1 <= csr_in.cwdata;
          default:           ;
        endcase
      end
      else begin
        csr_machine_reg.minstret <= csr_machine_reg.minstret + incr;
      end

      if (csr_machine_reg.mcountinhibit[0] == 0) begin
        csr_machine_reg.mcycle <= csr_machine_reg.mcycle + 1;
      end

      if (meip == 1) begin
        csr_machine_reg.mip.meip <= 1;
        cause                    <= interrupt_mach_extern;
      end
      else begin
        csr_machine_reg.mip.meip <= 0;
      end

      if (mtip == 1) begin
        csr_machine_reg.mip.mtip <= 1;
        cause                    <= interrupt_mach_timer;
      end
      else begin
        csr_machine_reg.mip.mtip <= 0;
      end

      if (msip == 1) begin
        csr_machine_reg.mip.msip <= 1;
        cause                    <= interrupt_mach_soft;
      end
      else begin
        csr_machine_reg.mip.msip <= 0;
      end

      exception <= 0;
      interrupt <= 0;
      dtrap     <= 0;

      if (csr_in.exception == 1 && dmode == 1) begin
        dtrap     <= csr_in.ecause == except_breakpoint ? 2'd1 : 2'd2;
        exception <= 1;
      end
      else if (csr_in.exception == 1 && ebreak == 1) begin
        dpc       <= csr_in.epc;
        dcause    <= 1;
        prv       <= mode;
        mode      <= m_mode;
        dmode     <= 1;
        dtrap     <= 1;
        exception <= 1;
      end
      else if (csr_in.exception == 1) begin
        csr_machine_reg.mstatus.mpie <= csr_machine_reg.mstatus.mie;
        csr_machine_reg.mstatus.mie  <= 0;
        csr_machine_reg.mstatus.mpp  <= mode;
        mode                         <= m_mode;
        csr_machine_reg.mepc         <= csr_in.epc;
        csr_machine_reg.mtval        <= csr_in.etval;
        csr_machine_reg.mcause       <= {24'b0, csr_in.ecause};
        exception                    <= 1;
        if (step == 1) begin
          dpc    <= {csr_machine_reg.mtvec[31:2], 2'b0};
          dcause <= 4;
          prv    <= m_mode;
          dmode  <= 1;
          dtrap  <= 1;
        end
      end
      else if ((halt | single) == 1) begin
        dpc       <= csr_in.mret ? csr_machine_reg.mepc : csr_in.npc;
        dcause    <= halt ? 3'd3 : 3'd4;
        prv       <= csr_in.mret ? csr_machine_reg.mstatus.mpp : mode;
        mode      <= m_mode;
        dmode     <= 1;
        dtrap     <= 1;
        interrupt <= 1;
      end
      else if (pending == 1) begin
        csr_machine_reg.mstatus.mpie <= csr_machine_reg.mstatus.mie;
        csr_machine_reg.mstatus.mie  <= 0;
        csr_machine_reg.mstatus.mpp  <= mode;
        mode                         <= m_mode;
        csr_machine_reg.mepc         <= csr_in.npc;
        csr_machine_reg.mtval        <= 0;
        csr_machine_reg.mcause       <= {1'b1, 23'b0, cause};
        interrupt                    <= 1;
      end

      mret <= 0;
      dret <= 0;

      if (csr_in.dret == 1) begin
        mode  <= prv;
        dmode <= 0;
        dret  <= 1;
        mret  <= 1;
      end
      else if (csr_in.mret == 1) begin
        csr_machine_reg.mstatus.mie  <= csr_machine_reg.mstatus.mpie;
        csr_machine_reg.mstatus.mpie <= 1;
        csr_machine_reg.mstatus.mpp  <= u_mode;
        if (single == 0) begin
          mode <= csr_machine_reg.mstatus.mpp;
          mret <= 1;
        end
      end

    end

  end

endmodule
