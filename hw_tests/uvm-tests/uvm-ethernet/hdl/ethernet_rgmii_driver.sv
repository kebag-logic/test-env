`ifndef ETHERNET_RGMII_DRIVER_SV
`define ETHERNET_RGMII_DRIVER_SV

`include "ethernet_type_pkg.sv"
import ethernet_type_pkg::*;

class ethernet_rgmii_driver extends uvm_driver #(ethernet_seq_item);
  `uvm_component_utils(ethernet_rgmii_driver)

  uvm_analysis_port #(ethernet_seq_item) raw_crc_pkt_ap;
  virtual rgmii_if rgmii_vif;
  virtual mac_ctrl_if mac_ctrl_vif;
  int cfg_ifg_val;
  ethernet_seq_item item;
  ethernet_seq_item crc_removed_item;
  byte frame[$];
  malform_type_t malformed_type;
  int malform_place;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    raw_crc_pkt_ap = new("raw_crc_pkt_ap", this);
    if (!uvm_config_db#(virtual rgmii_if)::get(this, "", "rgmii_vif", rgmii_vif))
      `uvm_fatal("ETH_RGMII_DRIVER", {"Error to get virtual interface :",get_full_name(),".vif"});
    if(!uvm_config_db #(virtual mac_ctrl_if)::get(this, "","mac_ctrl_vif", mac_ctrl_vif))
      `uvm_fatal("ETH_RGMII_DRIVER",{"Error to get virtual interface :",get_full_name(),".vif"});
  endfunction

  task run_phase(uvm_phase phase);
  forever begin
    
    seq_item_port.get_next_item(item);
    $cast(crc_removed_item, item.clone());
    crc_removed_item.crc = 'd0;
    `uvm_info("ETH_RGMII_DRIVER", $sformatf("Driving Ethernet frame on RGMII, Frame: %s",
                item.convert2string()), UVM_HIGH);

    if(item.is_malformed) begin
      malform_place = $urandom_range(1,_MALFORM_TYPE_COUNT-1);
    end
    else begin
      malform_place = NO_MALFORM;
    end

    repeat(7)begin
      frame.push_back(8'h55);
    end
    
    frame.push_back(8'hD5);
    // Append Destination MAC
    frame.push_back(item.dest_mac[47:40]);
    frame.push_back(item.dest_mac[39:32]);
    frame.push_back(item.dest_mac[31:24]);
    frame.push_back(item.dest_mac[23:16]);
    frame.push_back(item.dest_mac[15:8]);
    frame.push_back(item.dest_mac[7:0]);

    // Append Source MAC
    frame.push_back(item.src_mac[47:40]);
    frame.push_back(item.src_mac[39:32]);
    frame.push_back(item.src_mac[31:24]);
    frame.push_back(item.src_mac[23:16]);
    frame.push_back(item.src_mac[15:8]);
    frame.push_back(item.src_mac[7:0]);

    // Append EtherType
    frame.push_back(item.eth_type[15:8]);
    frame.push_back(item.eth_type[7:0]);

    // Append Payload
    foreach (item.data[i])
      frame.push_back(item.data[i]);

    // Append CRC
    frame.push_back(item.crc[7:0]);
    frame.push_back(item.crc[15:8]);
    frame.push_back(item.crc[23:16]);
    frame.push_back(item.crc[31:24]);

    if(malform_place != NO_MALFORM)begin
      case(malform_place)
        MALFORM_HEADER: corrupt_header();
        MALFORM_DATA: corrupt_data();
        MALFORM_CRC: corrupt_crc();
        default : ;
      endcase
    end

    // Drive each byte as two nibbles (high on rising, low on falling)
    foreach (frame[i]) begin
      byte b = frame[i];
      if(i == 0)
        crc_removed_item.start_time = $realtime;
      drive_nibble_pair(b[7:4], b[3:0]);
    end

    #2ns;
    rgmii_vif.rxd    <= 4'h0;
    rgmii_vif.rx_ctl  <= 1'b0;

    // Insert IFG
    cfg_ifg_val = mac_ctrl_vif.cfg_ifg;
    repeat(cfg_ifg_val)
      @(posedge rgmii_vif.rx_clk);

    if(malform_place == NO_MALFORM)
      raw_crc_pkt_ap.write(crc_removed_item);
    seq_item_port.item_done();
    frame = {};
  end
endtask

task automatic drive_nibble_pair(logic [3:0] high_nibble, logic [3:0] low_nibble);

  #2ns;
  rgmii_vif.rxd    <= low_nibble;
  rgmii_vif.rx_ctl  <= 1'b1;
  @(posedge rgmii_vif.rx_clk);

  #2ns;
  rgmii_vif.rxd    <= high_nibble;
  rgmii_vif.rx_ctl  <= 1'b1;
  @(negedge rgmii_vif.rx_clk);

endtask

function void corrupt_header();
  corrupt_bytes(ETH_HEADER_START, HEADER_LEN);
endfunction

function void corrupt_data();
  int payload_start = ETH_HEADER_START + HEADER_LEN;
  int payload_len = frame.size() - (payload_start + 4);
  if (payload_len > 0) begin
    int start = payload_start + $urandom_range(0, payload_len-1);
    corrupt_bytes(start, 5);
  end
endfunction

function void corrupt_crc();
  if (frame.size() >= FCS_LEN)
    corrupt_bytes(frame.size() - FCS_LEN, 4);
endfunction

function void corrupt_bytes(int start_idx, int num_bytes);
  for (int i = 0; i < num_bytes; i++) begin
    if ((start_idx + i) < frame.size()) begin
      byte old_val = frame[start_idx + i];
      byte rand_val = $urandom_range(1, 255);
      frame[start_idx + i] ^= rand_val;
    end
  end
endfunction

endclass : ethernet_rgmii_driver

`endif // ETHERNET_RGMII_DRIVER_SV
