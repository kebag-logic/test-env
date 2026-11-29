# Ethernet UVM Testbench with Verilator

This project contains a SystemVerilog UVM testbench for verifying an Ethernet MAC design using
Verilator.

## Directory Structure

```tree
.
├── ethernet_uvm_sim-sim/
├── hdl/
├── doc/
├── Makefile
├── output.vcd
├── axis_packets.txt
└── README.md
```

## Requirements

- Verilator (v5.038-g447ab12ce recommended)
- GNU Make
- Git
- UVM Library (set `UVM_HOME` to your UVM installation path)

## Environment Setup

Before running any tests, ensure the following environment variables are set:

```bash
export UVM_HOME=/path/to/uvm
export VERILATOR_ROOT=/path/to/verilator
```

## Example Environment Setup

Install dependencies: 

```bash
sudo apt-get update -y
sudo apt-get install make build-essential git help2man perl python3 make \
 gcc g++ libfl-dev zlib1g zlib1g-dev \
 ccache mold libgoogle-perftools-dev numactl perl-doc \
 autoconf flex bison clang clang-format-14 cmake gdb \
 graphviz lcov python3-clang yapf3 bear vim jq libz3-4 z3 libz3-dev -y
```
Setting up UVM and Verilator:

```bash
mkdir -p ~/v-bins/lib
export UVM_HOME=~/v-bins/lib/v-uvm
export PATH=$PATH:~/v-bins/bin

git clone -b current-patches-2 https://github.com/kebag-logics/uvm-verilator.git ~/uvm-verilator
ln -s ~/uvm-verilator/src $UVM_HOME

git clone -b v5.038 https://github.com/verilator/verilator.git ~/verilator
cd ~/verilator
autoconf && ./configure --prefix=$HOME/v-bins
make -j$(nproc)
make install

```

You may want to append the following lines to your ```.bashrc``` or ```.zshrc``` to persist the
environment:

```bash
echo 'export UVM_HOME=$HOME/v-bins/lib/v-uvm' >> ~/.bashrc
echo 'export PATH=$PATH:$HOME/v-bins/bin' >> ~/.bashrc
```
## Build the simulation

Clone the repository:

```bash
git clone --recursive https://github.com/kebag-logic/test-env.git
cd test-env
```
To compile the design and testbench with Verilator:
```bash
cd verification/uvm/ethernet
make simulate
```

## Use the Docker Container

For building Docker from the root directory of the repo:

```bash
docker build -t uvm-verilator:latest -f verification/tools/Dockerfile .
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

Each test prints `PASS`, `FAIL`, `XFAIL` (expected failure) or `XPASS` (an expected failure that
now passes), followed by its UVM report counts. A test with errors also lists them grouped by
message ID:

```text
Running ethernet_short_frame_test...
XFAIL ethernet_short_frame_test (expected failure)
      UVM_ERROR 52, UVM_FATAL 0, UVM_WARNING 121, sim time 58us
      [ETH_RX_MON] x50, first: UVM_ERROR AXIS packet too small: only 54 bytes
      [SHORT_FRAME] x2, first: UVM_ERROR MAC accepted 20 RX runt(s) as good frames
      full log: ethernet_uvm_sim-sim/ethernet_short_frame_test.log
```

The full log of each test, with the complete UVM report, is in `ethernet_uvm_sim-sim/<test>.log`.
`make run_all_tests VERBOSE=1` prints the full output of every test instead, and
`make test_summary UVM_TEST=<test>` prints the summary of a test that already ran. Tests in
`XFAIL_TESTS` fail against the current DUT:

* `ethernet_short_frame_test`: the MAC has no runt filter and accepts RX frames under 64 bytes.

The simulation uses 4 threads by default, or fewer on a machine with fewer CPUs. Change it with
`make run_all_tests THREADS=8`; never set it above the CPU count, the simulation gets far slower.

## Code coverage

Build an instrumented simulation and collect line, branch and toggle coverage of the DUT RTL:

```bash
make run_all_tests COVERAGE=1
```

After the last test, the merged coverage of all tests is printed:

```text
=== DUT coverage summary ===
lines: 85.3% (475 of 557 lines)
branches: 88.7% (291 of 328 branches)
toggles: 61.4% (357 of 581)
HTML report: ethernet_uvm_sim-cov-sim/coverage/html/index.html
```

A per-file table is printed above the summary, and the HTML report shows the hit count of every
line. Only the MAC RTL is reported, not the testbench or the UVM library.

* A single test also records coverage: `make run_test COVERAGE=1 UVM_TEST=ethernet_jumbo_frame_test`.
* `make coverage_report` merges every test recorded so far and prints the report again.
* The instrumented build lives in `ethernet_uvm_sim-cov-sim/`, so it does not replace the normal
  build. `make clean` removes both.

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

## Ethernet UVM Architecture
![Block Diagram](./doc/ethernet_uvm_architecture.png)

## Questions and Support

In case of questions or queries, feel free to open an [issue](https://github.com/kebag-logic/test-env/issues) on this repository.

Alternatively, you can contact the maintainer at:
**oguz.kahraman@kebag-logic.com**