`include "uvm_pkg.sv"
import uvm_pkg::*;
`include "ethernet_seq_item.sv"
`ifndef ETHERNET_DRIVER_SV
`define ETHERNET_DRIVER_SV
class ethernet_axis_driver extends uvm_driver #(ethernet_seq_item);
  `uvm_component_utils(ethernet_axis_driver)
  
  virtual axi_stream_if axis_tx_vif;
  virtual mac_ctrl_if mac_ctrl_vif;
  uvm_analysis_port #(ethernet_seq_item) tx_ap;

  function new(string name, uvm_component parent);
    super.new(name,parent);
    `uvm_info("[ETHERNET_DRIVER]","Driver created..",UVM_MEDIUM);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    tx_ap = new("tx_ap",this);
    if(!uvm_config_db #(virtual axi_stream_if)::get(this, "","axis_tx_vif", axis_tx_vif))
      `uvm_fatal("ETHERNET_DRIVER",{"Error to get virtual interface :",get_full_name(),".vif"});
    if(!uvm_config_db #(virtual mac_ctrl_if)::get(this, "","mac_ctrl_vif", mac_ctrl_vif))
      `uvm_fatal("ETHERNET_DRIVER",{"Error to get virtual interface :",get_full_name(),".vif"});
    `uvm_info("[ETHERNET_DRIVER]","End of build phase..",UVM_MEDIUM);
  endfunction

  task run_phase(uvm_phase phase);
    ethernet_seq_item item;
    ethernet_seq_item cloned_item;

    @(posedge axis_tx_vif.tready);
    repeat (5) @(posedge axis_tx_vif.aclk);

    forever begin
      seq_item_port.get_next_item(item);
      $cast(cloned_item,item.clone());
      tx_ap.write(cloned_item); // to the scoreboard
      `uvm_info("ETHERNET_DRIVER", "Got item, transmitting...",UVM_MEDIUM)
      mac_ctrl_vif.cfg_tx_enable = 'd1;
      send_ethernet_frame(item);
      seq_item_port.item_done();
    end
  endtask

  task send_ethernet_frame(ethernet_seq_item item);
    bit [7:0] bytes[];
    bit [63:0] word;
    int i;

    int payload_len = item.data.size();
    int total_len = 6 + 6 + 2 + payload_len;
    bytes = new[total_len];

    for(i=0;i<6;i++)
      bytes[i] = item.dest_mac[47-8*i-:8];

    for(i=0;i<6;i++)
      bytes[6+i] = item.src_mac[47-8*i-:8];
    
    bytes[12] = item.eth_type[15:8];
    bytes[13] = item.eth_type[7:0];

    for(i=0;i<payload_len;i++)
      bytes[14+i] = item.data[i];

    for(i=0; i <bytes.size(); i=i+8)begin
      word = '0;
      for(int j=0; j<8;j++)begin
        if((i+j) < bytes.size())
          word[j*8+:8] = bytes[i+j];
          //word[63-j*8-:8] = bytes[i+j];
      end

      drive_axis_word(word, ((i+8) >= bytes.size()),
                    ((i+8) >= bytes.size() ? bytes.size() - i : 8));
    end
  endtask

  task automatic drive_axis_word(bit [63:0] tdata, bit tlast,
                      int num_bytes);
    @(posedge axis_tx_vif.aclk)
    wait( axis_tx_vif.tready);
    axis_tx_vif.tvalid = 'd1;
    axis_tx_vif.tdata = tdata;
    axis_tx_vif.tlast = tlast;
    axis_tx_vif.tkeep = calculate_tkeep(num_bytes);
    $display("Sending word: 0x%0h", tdata);
    $display("Sending tlast: 0x%0h", tlast);
    $display("Sending word: 0x%0h", axis_tx_vif.tdata);
    $display("Tready: 0x%0h", axis_tx_vif.tready);
    $display("Tvalid: 0x%0h", axis_tx_vif.tvalid);
    $display("Tlast: 0x%0h", axis_tx_vif.tlast);
    $display("Tkeep: 0x%0h", axis_tx_vif.tkeep);
    wait( axis_tx_vif.tready && axis_tx_vif.tvalid);
    @(posedge axis_tx_vif.aclk)
    axis_tx_vif.tvalid = 'd0;
    axis_tx_vif.tdata = 'd0;
    axis_tx_vif.tlast = 'd0;
  endtask

  function bit [7:0] calculate_tkeep(int num_bytes);
    bit [7:0] tkeep;
    tkeep = 8'b0;
    for(int i=0; i<num_bytes; i++)
      tkeep[i] = 1'b1;
    return tkeep;
  endfunction

endclass

`endif 
