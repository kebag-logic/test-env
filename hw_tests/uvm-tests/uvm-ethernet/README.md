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

git clone https://github.com/verilator/verilator.git ~/verilator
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
git clone git@github.com:kebag-logic/test-env.git
cd test-env
git checkout ethernet_mac_tests
git submodule update --init --recursive
```
To compile the design and testbench with Verilator:
```bash
cd hw_tests/uvm-tests/uvm-ethernet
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

## Ethernet UVM Architecture
![Block Diagram](./doc/ethernet_uvm_architecture.png)

## Questions and Support

In case of questions or queries, feel free to open an [issue](https://github.com/kebag-logic/test-env/issues) on this repository.

Alternatively, you can contact the maintainer at:
**oguz.kahraman@kebag-logic.com**