`include "ethernet_seq_item.sv"
`include "ethernet_sequencer.sv"
`include "ethernet_sequence.sv"
`include "ethernet_axis_driver.sv"
`include "ethernet_monitor.sv"
`include "ethernet_scoreboard.sv"
`ifndef ETHERNET_ENV_SV
`define ETHERNET_ENV_SV
class ethernet_env extends uvm_env;
  `uvm_component_utils(ethernet_env);

  ethernet_scoreboard scoreboard;
  ethernet_monitor monitor;
  ethernet_sequencer sequencer;
  ethernet_axis_driver driver;

  function new(string name, uvm_component parent);
    super.new(name,parent);
    `uvm_info("[ETH_ENV]","Environment created..",UVM_MEDIUM);
  endfunction : new

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    sequencer = ethernet_sequencer::type_id::create("sequencer",this);
    driver = ethernet_axis_driver::type_id::create("driver",this);
    //scoreboard = ethernet_scoreboard::type_id::create("scoreboard",this);
    monitor = ethernet_monitor::type_id::create("monitor",this);
    if (sequencer == null)
      `uvm_fatal("ENV", "Failed to create sequencer");
    `uvm_info("[ETH_ENV]","End of build phase..",UVM_MEDIUM);
  endfunction : build_phase

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    // driver to sequencer
    driver.seq_item_port.connect(sequencer.seq_item_export);
    // driver to scoreboard
    //driver.tx_ap.connect(scoreboard.expected_fifo.analysis_export);
    // monitor to scoreboard
    //monitor.item_collected_port.connect(scoreboard.actual_fifo.analysis_export);
    `uvm_info("[ETH_ENV]","End of connect phase..",UVM_MEDIUM);
  endfunction : connect_phase

endclass : ethernet_env

`endif

