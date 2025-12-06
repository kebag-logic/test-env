/**
 * @file ethernet_seq_item.sv
 * @brief UVM sequence item for Ethernet packets.
 *
 * This class defines the data structure for Ethernet packets, including MAC addresses,
 * ethertype, payload, and CRC. It includes constraints for valid/invalid and jumbo frames.
 *
 * @author Oguz Kahraman
 * @version 1.0
 * @date 2025-05-29
 * @copyright Kebag Logic
 */

`ifndef ETHERNET_SEQ_ITEM_SV
`define ETHERNET_SEQ_ITEM_SV
`include "uvm_macros.svh"
import uvm_pkg::*;
`include "ethernet_type_pkg.sv"
import ethernet_type_pkg::*;
`include "parameters.svh"

class ethernet_seq_item extends uvm_sequence_item;

  /// Dynamic array of payload data
  rand bit [BYTE_WIDTH-1:0] data[];
  /// Destination MAC Address
  bit [(BYTE_WIDTH*DST_MAC_LEN)-1:0] dest_mac;
  /// Source MAC Address
  bit [(BYTE_WIDTH*SRC_MAC_LEN)-1:0] src_mac;
  /// Ethernet Type
  bit [(BYTE_WIDTH*ETH_TYPE_LEN)-1:0] eth_type;
  /// CRC
  bit [(BYTE_WIDTH*FCS_LEN)-1:0] crc;

  /// Metadata flags
  /// Set 1 to generate jumbo frame from test.
  bit is_jumbo;
  /// Set 1 to generate short frame(1-45) if jumbo is deasserted(0).
  /// Set 1 to generate too long frame frame(between 9000 - 9500) if jumbo is asserted(1).
  bit is_invalid_frame;
  /// Set 1 in order to provide malformed packet to DUT, applicable for only RX path.
  bit is_malformed;

  /// Timing info for performance measurement
  realtime start_time;
  realtime end_time;

  /// Payload length constraints
  constraint c_payload_length {
    if(is_invalid_frame) {
      if(!is_jumbo) data.size() inside {[1:(MIN_ETH_PAYLOAD-1)]};
      else data.size() inside {[(MAX_JUMBO_FRAME_PAYLOAD+1):MAX_TOO_LONG_FRAME_PAYLOAD]};
    }
    else{
      if(!is_jumbo) data.size() inside {[MIN_ETH_PAYLOAD:MAX_NORMAL_ETH_PAYLOAD]};
      else data.size() inside {[(MAX_NORMAL_ETH_PAYLOAD+1):MAX_JUMBO_FRAME_PAYLOAD]};
    }
  };

  `uvm_object_utils_begin(ethernet_seq_item)
    `uvm_field_array_int(data, UVM_ALL_ON)
    `uvm_field_int(dest_mac, UVM_ALL_ON)
    `uvm_field_int(src_mac, UVM_ALL_ON)
    `uvm_field_int(eth_type, UVM_ALL_ON)
    `uvm_field_int(crc, UVM_NOPACK | UVM_NOCOMPARE)
  `uvm_object_utils_end

  /**
   * @brief Constructor
   * @param name Name of the component
   */
  function new(string name = "ethernet_seq_item");
    super.new(name);
  endfunction

  /**
   * @brief Print packet information
   */
  function string convert2string();
    string s;
    s = $sformatf("\nDest MAC: %h,\nSource MAC: %h,\nEth type: %h,\nPayload: %p,\nCRC: %h,\nPayload_size: %d",
                  dest_mac, src_mac, eth_type, data, crc, data.size());
    return s;
  endfunction

endclass
`endif

