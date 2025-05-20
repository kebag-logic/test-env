# Ethernet UVM Testbench with Verilator

This project contains a SystemVerilog UVM testbench for verifying an Ethernet MAC design using
Verilator.

## Directory Structure

```tree
.
├── ethernet_uvm_sim-sim/
├── hdl/
├── Makefile
├── output.vcd
├── axis_packets.txt
└── README.md
```

## Requirements

- Verilator (v5.032-46-g447ab12ce recommended)
- GNU Make
- Git
- UVM Library (set `UVM_HOME` to your UVM installation path)

## Environment Setup

Before running any tests, ensure the following environment variables are set:

```bash
export UVM_HOME=/path/to/uvm
export VERILATOR_ROOT=/path/to/verilator
```

## Build the simulation

Clone the repository:

```bash
git clone https://github.com/kebag-logic/test-env.git
cd test-env
git submodule update --init --recursive
```
To compile the design and testbench with Verilator:
```bash
cd test-env/hw_tests/uvm-tests/uvm-ethernet
make simulate
```

## Use the Docker Container

For building Docker from the root directory of the repo:

```bash
docker build -t uvm-verilator:latest -f hw_tests/tools/Dockerfile .
```

After built is done, you can run in interactive mode:

```bash
docker run -it uvm-verilator:latest /bin/bash
```
Then manually build inside of the container and run specific test or any other command:

```bash
make simulate

make run_test UVM_TEST=ethernet_jumbo_frame_test
```
or

```bash
make run_all_tests
```

## Run a specific test

You can specify a test to run by setting UVM_TEST:

```bash
make run_test UVM_TEST=ethernet_tx_throughput_test
```

All output is logged to the console, and the test is considered passed if both of the following
appear in the log:

```yaml
--- UVM Report Summary ---

** Report counts by severity
UVM_INFO :   30
UVM_WARNING :   71
UVM_ERROR :    0
UVM_FATAL :    0
```
## Run all tests

To run all predefined tests:

```bash
make run_all_tests
```

## Clean build Artifacts

To remove all generated files:

```bash
make clean
 ```

## Available Tests

* ethernet_basic_test
* inter_frame_reset_test
* ethernet_jumbo_frame_test
* ethernet_rx_throughput_test
* ethernet_tx_throughput_test
* ethernet_short_frame_test
* ethernet_too_long_frame_test
* ethernet_mix_frame_test
* ethernet_crc_fail_test

You can check for more information [Kebag-logic RGMII MAC Test Plan](https://kebag-logic.com/redirect-index-2532176562193/docs/books/test-plans/page/test-plan-unit-testing-ethernet-mac-1g-with-rgmii-interface)

## Questions and Support

In case of questions or queries, feel free to open an [issue](https://github.com/kebag-logic/test-env/issues) on this repository.

Alternatively, you can contact the maintainer at:
**oguz.kahraman@kebag-logic.com**