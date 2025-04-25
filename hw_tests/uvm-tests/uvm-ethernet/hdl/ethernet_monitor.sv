`ifndef ETHERNET_MONITOR_SV
`define ETHERNET_MONITOR_SV

import ethernet_pkg::*;

class ethernet_monitor extends uvm_monitor;
  `uvm_component_utils(ethernet_monitor);

  virtual rgmii_if rgmii_vif;
  ethernet_monitor_dir_t direction;

  // analysis port to send the transaction to the scoreboard
  uvm_analysis_port #(ethernet_seq_item) item_collected_port;

  ethernet_seq_item eth_pkt_collected;

  function new(string name, uvm_component parent);
    super.new(name,parent);
    eth_pkt_collected = new();
    item_collected_port = new("item_collected_port",this);
  endfunction : new

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if(!uvm_config_db#(virtual rgmii_if)::get(this,"","rgmii_vif",rgmii_vif))
      `uvm_fatal("ETH_MON","rgmii_vif cannot be found");
    if (!uvm_config_db#(ethernet_monitor_dir_t)::get(this, "", "direction", direction))
      `uvm_fatal("ETH_MON", "Failed to get monitor direction");
    `uvm_info("ETH_MON", $sformatf("Direction = %s", direction.name()), UVM_MEDIUM);
  endfunction : build_phase

  virtual task run_phase(uvm_phase phase);
    byte current_byte;
    bit valid_byte;
    byte byte_array[$];
    int byte_count = 0;

    forever begin
      @(posedge direction == ETH_MON_TX ? rgmii_vif.tx_ctl : rgmii_vif.rx_ctl);
      // wait for the preamble 7 bytes of 0x55
      repeat(7)begin
        read_rgmii_byte(current_byte,valid_byte);
        if(current_byte != 8'h55 && valid_byte)
        `uvm_fatal("ETH_MON",$sformatf("Unexpected byte: %02X in the preamble",current_byte));
      end
      // check the start frame delimiter
      read_rgmii_byte(current_byte,valid_byte);
      if(current_byte != 8'hd5 && valid_byte)
        `uvm_fatal("ETH_MON",$sformatf("Unexpected byte: %02X in the SFD",current_byte));

      // Two ways can be implemented:
      // 1-) Convey preamble and SFD as well to the scoreboard and add these information
      // to axis packet in the scoreboard because axis packet from driver does not include
      // this part.
      // 2-) These parts are already checked in here therefore delete for direct comparison
      // in the scorebaord with the axis packet from the driver.
      byte_array.delete();
      byte_count = 0;

      while(direction == ETH_MON_TX ? rgmii_vif.tx_ctl : rgmii_vif.rx_ctl)begin
        read_rgmii_byte(current_byte,valid_byte);
        if(valid_byte) begin
          byte_array.push_back(current_byte);
          byte_count++;
        end
      end

      if(byte_array.size() >= 14) begin
        // dest Mac
        eth_pkt_collected.dest_mac = {
          byte_array[0], byte_array[1], byte_array[2],
          byte_array[3], byte_array[4], byte_array[5]
        };
        // source Mac
        eth_pkt_collected.src_mac = {
          byte_array[6], byte_array[7], byte_array[8],
          byte_array[9], byte_array[10], byte_array[11]
        };
        // eth type
        eth_pkt_collected.eth_type = {byte_array[12], byte_array[13]};
        // payload
        eth_pkt_collected.data = new[byte_array.size() - (14+4)];
        for(int i=14; i < byte_array.size() - 4; i++)
          eth_pkt_collected.data[i-14] = byte_array[i];
        // CRC
        eth_pkt_collected.crc = {byte_array[byte_array.size()-1],
                                 byte_array[byte_array.size()-2],
                                 byte_array[byte_array.size()-3],
                                 byte_array[byte_array.size()-4]};
        `uvm_info("ETH_MON", $sformatf("Packet captured: %d bytes..",byte_array.size()), UVM_MEDIUM);
        item_collected_port.write(eth_pkt_collected);
        `uvm_info("ETH_MON", eth_pkt_collected.convert2string(), UVM_MEDIUM);
      end
      else
        `uvm_info("ETH_MON", $sformatf("Invalid packet captured: %d bytes..",byte_array.size()), UVM_MEDIUM);
    end
  endtask : run_phase

  task automatic read_rgmii_byte(output byte data, output bit valid);
  static int byte_number = 1;
  bit [3:0] data_h, data_l;

  if (direction == ETH_MON_TX) begin
    @(posedge rgmii_vif.tx_clk);
      data_l = rgmii_vif.txd;
    @(negedge rgmii_vif.tx_clk);
      data_h = rgmii_vif.txd;
    valid = rgmii_vif.tx_ctl;
  end else begin
    @(posedge rgmii_vif.rx_clk);
      data_l = rgmii_vif.rxd;
    @(negedge rgmii_vif.rx_clk);
      data_h = rgmii_vif.rxd;
    valid = rgmii_vif.rx_ctl;
  end

  data = {data_h, data_l};
endtask

endclass : ethernet_monitor

`endif

