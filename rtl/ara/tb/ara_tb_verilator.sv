// Copyright 2021 ETH Zurich and University of Bologna.
// Solderpad Hardware License, Version 0.51, see LICENSE for details.
// SPDX-License-Identifier: SHL-0.51
//
// Drop-in replacement for ara/hardware/tb/ara_tb_verilator.sv (same module
// name and ports, so Ara's ara_tb.cpp is used unchanged) that additionally
// writes an instruction trace for the ETISS comparison:
//
//   +itrace=<file>   one line per committed instruction:
//                    "<pc>, <n>, <cycle>, <delta>"
//                    pc hex, n = running instruction count (hex), cycle and
//                    delta (cycles since the previous commit) decimal.
//
// CVA6 commits up to two instructions per cycle (port 0 first); the second one
// then has delta 0. Dropped commits (commit_drop) are not instructions.

module ara_tb_verilator #(
    parameter int unsigned NrLanes = 0,
    parameter int unsigned VLEN    = 0
  )(
    input  logic        clk_i,
    input  logic        rst_ni,
    output logic [63:0] exit_o
  );

  localparam AxiAddrWidth     = 64;
  localparam AxiWideDataWidth = 64 * NrLanes / 2;

  ara_testharness #(
    .NrLanes     (NrLanes         ),
    .VLEN        (VLEN            ),
    .AxiAddrWidth(AxiAddrWidth    ),
    .AxiDataWidth(AxiWideDataWidth)
  ) dut (
    .clk_i (clk_i ),
    .rst_ni(rst_ni),
    .exit_o(exit_o)
  );

  // End of computation
  always @(posedge clk_i) begin
    if (exit_o[0]) begin
      if (exit_o >> 1) begin
        $warning("Core Test ", $sformatf("*** FAILED *** (tohost = %0d)", (exit_o >> 1)));
      end else begin
        $display("[hw-cycles]: %d", int'(dut.runtime_buf_q));
        $info("Core Test ", $sformatf("*** SUCCESS *** (tohost = %0d)", (exit_o >> 1)));
      end
      if (itrace_fd != 0) $fclose(itrace_fd);
      if (atrace_fd != 0) $fclose(atrace_fd);
      $finish(exit_o >> 1);
    end
  end

  // Instruction trace
  int itrace_fd = 0;
  longint unsigned cycle = 0, last_commit_cycle = 0, n_instr = 0;

  initial begin
    string path;
    if ($value$plusargs("itrace=%s", path)) begin
      itrace_fd = $fopen(path, "w");
      if (itrace_fd == 0) $fatal(1, "cannot open itrace file %s", path);
    end
  end

  always @(posedge clk_i) begin
    cycle <= cycle + 1;
    if (rst_ni && itrace_fd != 0) begin
      for (int p = 0; p < 2; p++) begin
        if (dut.i_ara_soc.i_system.i_ariane.commit_ack_commit_id[p] &&
            !dut.i_ara_soc.i_system.i_ariane.commit_drop_id_commit[p]) begin
          n_instr = n_instr + 1;
          $fwrite(itrace_fd, "%08x, %08x, %0d, %0d\n",
                  dut.i_ara_soc.i_system.i_ariane.commit_instr_id_commit[p].pc[31:0],
                  n_instr[31:0], cycle, cycle - last_commit_cycle);
          last_commit_cycle = cycle;
        end
      end
    end
  end

  // Ara event trace (+atrace=<file>), same cycle count as the itrace:
  //   <cycle> A <insn>                     CVA6 -> Ara request accepted by the dispatcher
  //   <cycle> D <state>                    dispatcher state (0 normal, 1 wait_idle, 2 wait_idle_flush, 3 reshuffle)
  //   <cycle> Q <id> <op> <vd> <vs1> <vs2> <vl> <sew> <emul>
  //                                        sequencer accepted a vinsn (incl. injected reshuffle uops)
  //   <cycle> S <pe> <id> / E <pe> <id>    vinsn id starts / ends on PE (0..NrLanes-1 lanes,
  //                                        then load, store, mask, slide)
  int atrace_fd = 0;
  logic [1:0] atr_state_q = '0;
  logic [NrLanes+3:0][7:0] atr_running_q = '0;

  initial begin
    string path;
    if ($value$plusargs("atrace=%s", path)) begin
      atrace_fd = $fopen(path, "w");
      if (atrace_fd == 0) $fatal(1, "cannot open atrace file %s", path);
    end
  end

  always @(posedge clk_i) begin
    if (rst_ni && atrace_fd != 0) begin
      if (dut.i_ara_soc.i_system.i_ara.i_dispatcher.acc_req_i.req_valid &&
          dut.i_ara_soc.i_system.i_ara.i_dispatcher.acc_resp_o.req_ready)
        $fwrite(atrace_fd, "%0d A %08x\n", cycle, dut.i_ara_soc.i_system.i_ara.i_dispatcher.acc_req_i.insn);
      if (dut.i_ara_soc.i_system.i_ara.i_dispatcher.state_q != atr_state_q) begin
        $fwrite(atrace_fd, "%0d D %0d\n", cycle, dut.i_ara_soc.i_system.i_ara.i_dispatcher.state_q);
        atr_state_q <= dut.i_ara_soc.i_system.i_ara.i_dispatcher.state_q;
      end
      if (dut.i_ara_soc.i_system.i_ara.i_sequencer.ara_req_valid_i &&
          dut.i_ara_soc.i_system.i_ara.i_sequencer.ara_req_ready_o)
        $fwrite(atrace_fd, "%0d Q %0d %0d %0d %0d %0d %0d %0d %0d\n", cycle,
                dut.i_ara_soc.i_system.i_ara.i_sequencer.vinsn_id_n,
                dut.i_ara_soc.i_system.i_ara.i_sequencer.ara_req_i.op,
                dut.i_ara_soc.i_system.i_ara.i_sequencer.ara_req_i.vd,
                dut.i_ara_soc.i_system.i_ara.i_sequencer.ara_req_i.vs1,
                dut.i_ara_soc.i_system.i_ara.i_sequencer.ara_req_i.vs2,
                dut.i_ara_soc.i_system.i_ara.i_sequencer.ara_req_i.vl,
                dut.i_ara_soc.i_system.i_ara.i_sequencer.ara_req_i.vtype.vsew,
                dut.i_ara_soc.i_system.i_ara.i_sequencer.ara_req_i.emul);
      for (int p = 0; p < NrLanes + 4; p++) begin
        for (int v = 0; v < 8; v++) begin
          if (dut.i_ara_soc.i_system.i_ara.i_sequencer.pe_vinsn_running_q[p][v] && !atr_running_q[p][v])
            $fwrite(atrace_fd, "%0d S %0d %0d\n", cycle, p, v);
          if (!dut.i_ara_soc.i_system.i_ara.i_sequencer.pe_vinsn_running_q[p][v] && atr_running_q[p][v])
            $fwrite(atrace_fd, "%0d E %0d %0d\n", cycle, p, v);
        end
        atr_running_q[p] <= dut.i_ara_soc.i_system.i_ara.i_sequencer.pe_vinsn_running_q[p];
      end
    end
  end

endmodule : ara_tb_verilator
