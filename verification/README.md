# Verification

SystemVerilog UVM testbenches simulated with Verilator.

| Project | Contents |
|---|---|
| `uvm/ethernet/` | 1G Ethernet MAC (RGMII) testbench, see its [README](uvm/ethernet/README.md) |
| `uvm/mem/` | Small memory read/write UVM example |
| `uvm/template/` | Makefile template used by `tools/populate-new-tests.sh` |
| `tools/Dockerfile` | Image with Verilator and the patched UVM library |

Each project has its own Makefile. Build the Docker image from the repository root, then run a
project inside the container:

```bash
docker build -t uvm-verilator:latest -f verification/tools/Dockerfile .
docker run -it uvm-verilator:latest /bin/bash

make run_all_tests                 # Ethernet testbench (default directory)
make -C ../mem simulate           # memory example
```

Create a new project from the template:

```bash
verification/tools/populate-new-tests.sh generate <name>   # creates uvm/<name>/
```
