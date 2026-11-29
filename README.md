# Test-Env

Verification framework by Kebag Logic. Today it holds SystemVerilog UVM testbenches that run on
the open-source [Verilator](https://github.com/verilator/verilator) simulator, using a
[UVM library patched for Verilator](https://github.com/kebag-logics/uvm-verilator).

The main testbench verifies a 1G Ethernet MAC with an RGMII interface
(`eth_mac_1g_rgmii_fifo`, from the [fpga-avb-ethernet](https://github.com/kebag-logics/fpga-avb-ethernet)
submodule).

## Quick start

The Docker image builds Verilator and the patched UVM, so no local toolchain is needed.

```bash
git clone --recursive https://github.com/kebag-logic/test-env.git
cd test-env
docker build -t uvm-verilator:latest -f verification/tools/Dockerfile .
docker run -it uvm-verilator:latest /bin/bash

# inside the container
make run_all_tests
```

A test passes when its log reports `UVM_ERROR : 0` and `UVM_FATAL : 0`.

The same container also runs the small memory example:
`make -C ../mem simulate`.

To start a new UVM project from the template:
`verification/tools/populate-new-tests.sh generate <name>` creates `verification/uvm/<name>/`.

For a native setup (no Docker), see the
[Ethernet testbench README](verification/uvm/ethernet/README.md).

## Ethernet MAC tests

| Test | Checks |
|---|---|
| `ethernet_basic_test` | TX and RX frames pass through unchanged |
| `inter_frame_reset_test` | DUT reset between frame batches |
| `ethernet_jumbo_frame_test` | Jumbo frames on TX and RX |
| `ethernet_tx_throughput_test` | TX line rate |
| `ethernet_rx_throughput_test` | RX line rate |
| `ethernet_short_frame_test` | TX pads runts to 64 bytes; RX drops runts |
| `ethernet_too_long_frame_test` | Frames above 9000 bytes of payload |
| `ethernet_mix_frame_test` | Random mix of normal, jumbo and malformed frames |
| `ethernet_crc_fail_test` | RX drops frames with a bad FCS |

**Known failure:** `ethernet_short_frame_test` fails against the current MAC. The MAC has no
minimum-length filter, so it accepts RX frames shorter than 64 bytes that carry a valid FCS. The
test is listed in `XFAIL_TESTS` in the Makefile, so `make run_all_tests` reports it as an expected
failure and fails if it starts passing. Remove it from that list once the MAC drops runts.

Testbench architecture, test plan and per-test commands are in the
[Ethernet testbench README](verification/uvm/ethernet/README.md).

## Repository layout

| Path | Contents |
|---|---|
| `verification/uvm/ethernet/` | Ethernet MAC UVM testbench |
| `verification/uvm/mem/` | Small memory UVM example |
| `verification/uvm/template/` | Makefile template for new UVM projects |
| `verification/tools/` | Dockerfile and the new-project scaffold script |
| `external/` | Git submodules (MAC RTL, `tsn-gen`) |

## License

MIT, see [LICENSE](LICENSE). The Ethernet MAC RTL in `external/fpga-avb-ethernet` is based on
[verilog-ethernet](https://github.com/alexforencich/verilog-ethernet) by Alex Forencich (MIT).
