FROM ubuntu:22.04

LABEL version="0.1"
LABEL description="Docker Image for Building/Testing Verilator"

# Update and install in one layer so a cached package index never goes stale
RUN apt-get update -y \
 && apt-get install -y make build-essential git help2man perl python3 \
 gcc g++ libfl-dev zlib1g zlib1g-dev \
 ccache mold libgoogle-perftools-dev numactl perl-doc \
 autoconf flex bison clang clang-format-14 cmake gdb \
 graphviz lcov python3-clang yapf3 bear vim jq libz3-4 z3 libz3-dev \
 && rm -rf /var/lib/apt/lists/*

RUN useradd -m kl-dev
USER kl-dev
WORKDIR /home/kl-dev/

RUN touch .bashrc \
 && echo "UVM_HOME=/home/kl-dev/v-bins/lib/v-uvm" >> .bashrc \
 && echo "PATH=$PATH:/home/kl-dev/v-bins/bin/" >> .bashrc

ENV PATH="$PATH:/home/kl-dev/v-bins/bin/"
ENV UVM_HOME="/home/kl-dev/v-bins/lib/v-uvm"

RUN mkdir -p /home/kl-dev/v-bins/lib/

# Pin tool versions so the container matches the validated local setup
ARG UVM_VERILATOR_REF=67d94fb
ARG VERILATOR_VERSION=v5.038

RUN git clone -b current-patches-2 https://github.com/kebag-logics/uvm-verilator.git uvm-verilator \
 && git -C uvm-verilator checkout ${UVM_VERILATOR_REF}

RUN ln -s /home/kl-dev/uvm-verilator/src  \
 /home/kl-dev/v-bins/lib/v-uvm
 
RUN git clone --depth 1 -b ${VERILATOR_VERSION} https://github.com/verilator/verilator.git /home/kl-dev/verilator
WORKDIR /home/kl-dev/verilator

RUN autoconf && ./configure --prefix /home/kl-dev/v-bins/ \
 && make -j$(nproc) && make install

WORKDIR /home/kl-dev/

# Copy the testbench and DUT files into the container
COPY --chown=kl-dev:kl-dev verification /home/kl-dev/verification/
COPY --chown=kl-dev:kl-dev external /home/kl-dev/external/

# Set working directory to the UVM test path
WORKDIR /home/kl-dev/verification/uvm/ethernet/

# Build by default
CMD ["make", "simulate"]
