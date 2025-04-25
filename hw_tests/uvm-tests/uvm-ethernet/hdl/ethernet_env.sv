`include "ethernet_pkg.sv"
`include "ethernet_seq_item.sv"
`include "ethernet_sequencer.sv"
`include "ethernet_sequence.sv"
`include "ethernet_axis_driver.sv"
`include "ethernet_monitor.sv"
`include "ethernet_scoreboard.sv"
`ifndef ETHERNET_ENV_SV
`define ETHERNET_ENV_SV
import ethernet_pkg::*;

class ethernet_env extends uvm_env;
  `uvm_component_utils(ethernet_env);

  ethernet_scoreboard scoreboard;
  ethernet_monitor tx_monitor;
  ethernet_sequencer sequencer;
  ethernet_axis_driver driver;

  virtual mac_ctrl_if mac_ctrl_vif;

  function new(string name, uvm_component parent);
    super.new(name,parent);
  endfunction : new

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    sequencer = ethernet_sequencer::type_id::create("sequencer",this);
    driver = ethernet_axis_driver::type_id::create("driver",this);
    scoreboard = ethernet_scoreboard::type_id::create("scoreboard",this);
    uvm_config_db #(ethernet_monitor_dir_t)::set(this, "tx_monitor", "direction", ETH_MON_TX);
    tx_monitor = ethernet_monitor::type_id::create("tx_monitor",this);

    if(!uvm_config_db #(virtual mac_ctrl_if)::get(this, "","mac_ctrl_vif", mac_ctrl_vif))
      `uvm_fatal("ETHERNET_DRIVER",{"Error to get virtual interface :",get_full_name(),".vif"});
  endfunction : build_phase

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    // driver to sequencer
    driver.seq_item_port.connect(sequencer.seq_item_export);
    // driver to scoreboard
    driver.tx_ap.connect(scoreboard.expected_fifo.analysis_export);
    // monitor to scoreboard
    tx_monitor.item_collected_port.connect(scoreboard.actual_fifo.analysis_export);
    mac_ctrl_vif.cfg_tx_enable = 'd1;
    mac_ctrl_vif.cfg_rx_enable = 'd1;
    mac_ctrl_vif.cfg_ifg = 'd12;
  endfunction : connect_phase

endclass : ethernet_env

`endif

