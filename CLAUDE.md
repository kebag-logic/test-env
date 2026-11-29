# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

Test-Env is a verification framework (Kebag Logic). Its content is the SystemVerilog **UVM testbenches simulated with Verilator** under `verification/uvm/` (`ethernet`, the small `mem` example, and `template`).

Submodules in `external/` (run `git submodule update --init --recursive`):
- `fpga-avb-ethernet` — provides the Ethernet MAC RTL (DUT) used by `verification/uvm/ethernet` (`hdl/ethernet_rgmii/*.v`, top `eth_mac_1g_rgmii_fifo`).
- `tsn-gen`

## Toolchain requirements

Simulation needs Verilator 5.x with `--timing` and a **patched UVM for Verilator** (`kebag-logics/uvm-verilator`, branch `current-patches-2`). Env vars:
- `UVM_HOME` — UVM source dir containing `uvm.sv` (e.g. `~/v-bins/lib/v-uvm` symlinked to `uvm-verilator/src`).
- `VERILATOR_ROOT` — optional; if set, `$VERILATOR_ROOT/bin/verilator` is used.

`verification/tools/Dockerfile` builds this environment (see `verification/uvm/ethernet/README.md` for native setup steps).

## Commands

Ethernet testbench (run from `verification/uvm/ethernet/`):
```bash
make simulate                                   # build + run default test (ethernet_basic_test)
make run_test UVM_TEST=ethernet_jumbo_frame_test # run one test (requires sim already built)
make run_all_tests                              # build + run every test in the Makefile TESTS list
make clean
```
A test passes only if the log contains `UVM_ERROR : 0` and `UVM_FATAL : 0` (the Makefile greps for these; a non-zero count fails `make`). Sim outputs `output.vcd` and `axis_packets.txt` (AXI TX log) in the working dir; build goes to `ethernet_uvm_sim-sim/`.

`run_all_tests` prints PASS/FAIL/XFAIL/XPASS per test (output goes to `ethernet_uvm_sim-sim/<test>.log`). Tests in `XFAIL_TESTS` are known DUT failures: the target fails if one of them passes. `THREADS` (default 4, capped at the CPU count: more threads than CPUs makes Verilator spin-wait, ~500x slower) sets Verilator `--threads`. `COVERAGE=1` builds an instrumented sim in `ethernet_uvm_sim-cov-sim/` (line + toggle), each test writes `coverage/<test>.dat`, and `coverage_report` (run automatically at the end of `run_all_tests COVERAGE=1`) merges them with `verilator_coverage` + `lcov`, filtered to the DUT RTL. CI (`.github/workflows/uvm-tests.yml`) builds the Docker image and runs `run_all_tests` plus the `mem` example.

Docker for the ethernet bench (from repo root):
```bash
docker build -t uvm-verilator:latest -f verification/tools/Dockerfile .
docker run -it uvm-verilator:latest /bin/bash   # then make simulate / run_test inside
```

Scaffold a new UVM project: `verification/tools/populate-new-tests.sh generate <name>` — creates `verification/uvm/<name>/hdl/` with empty `<name>_*.sv` files and copies `template/Makefile` (substituting `@@PROJECT_NAME@@`).

## Ethernet testbench architecture

Diagram: `verification/uvm/ethernet/doc/ethernet_uvm_architecture.png`.

- **Compilation model**: Verilator is given `uvm.sv` + every `hdl/*.sv` (wildcard) + the submodule MAC RTL as one compile. `tb_top.sv` only `include`s `ethernet_base_test.sv` (which pulls in env → agents → scoreboard, etc.); derived test files are picked up by the wildcard. All files use `` `ifndef `` include guards — keep that pattern. A new test must also be added to the `TESTS` list in the Makefile to be part of `run_all_tests`.
- **tb_top.sv**: instantiates DUT `eth_mac_1g_rgmii_fifo`, the interfaces (`axi_stream_if` tx/rx, `rgmii_if`, `mac_ctrl_if`, `dut_if` for resets), generates jittered clocks (125 MHz gtx_clk/gtx_clk90 pair sharing jitter via a queue, RGMII rx_clk, 200 MHz logic_clk; jitter controlled by `SKEW_MAX`/`SKEW_PROB`), and publishes virtual interfaces to `uvm_config_db` under keys `axis_tx_vif`, `axis_rx_vif`, `rgmii_vif`, `mac_ctrl_vif`, `dut_if`.
- **ethernet_env**: two `ethernet_scoreboard` instances (tx, rx), `ethernet_tx_agent`, `ethernet_rx_agent`, `mac_status_monitor`. Drives `cfg_tx_enable`/`cfg_rx_enable`/`cfg_ifg` on `mac_ctrl_if` in `connect_phase` (IFG from config_db `cfg_ifg`, default `DEFAULT_IFG`=12).
  - TX path: AXI-Stream driver (`ethernet_axis_driver`) → DUT → RGMII; driver's `tx_ap` feeds expected, `ethernet_tx_monitor` (RGMII side) feeds actual.
  - RX path: RGMII driver (`ethernet_rgmii_driver`) → DUT → AXI-Stream; driver's `raw_crc_pkt_ap` feeds expected, `ethernet_rx_monitor` feeds actual.
- **Tests** extend `ethernet_base_test` (which only builds `env`). Typical `run_phase`: run `reset_sequence`, configure `ethernet_sequence` knobs (`num_pkt`, `is_jumbo`, malform type, ...), set `env.tx_scoreboard.expected_pkt_count` / `env.mac_status_mon.expected_rx_count`, start the sequence on both tx and rx sequencers, then fork waiting on `pkt_received_event`/`rx_done_event` against a timeout.
- **Shared constants**: `parameters.svh` (AXIS width 64, FIFO depths, clock periods, jitter) and `ethernet_type_pkg.sv` (frame-format constants, `malform_type_t` for negative tests).

## Conventions

Source files use Doxygen-style comments (`@file`, `@brief`, `@class`/`@extends`, `@param`, `///` member docs) — follow this in new/edited SV files.
