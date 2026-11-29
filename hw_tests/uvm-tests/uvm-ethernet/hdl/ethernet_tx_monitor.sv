/* 
 * @file ethernet_tx_monitor.sv
 * @brief UVM monitor for capturing Ethernet frames transmitted over RGMII interface.
 *
 * This monitor observes the RGMII transmit signals and reconstructs Ethernet packets
 * for analysis. It validates preamble, SFD, extracts MAC addresses, ethertype,
 * payload, and CRC, and sends the result via a UVM analysis port.
 *
 * @author Oguz Kahraman
 * @version 1.0
 * @date 2025-05-29
 * @copyright Kebag Logic
 */
`ifndef ETHERNET_TX_MONITOR_SV
`define ETHERNET_TX_MONITOR_SV

`include "ethernet_type_pkg.sv"
import ethernet_type_pkg::*;

/**
 * @class ethernet_tx_monitor
 * @extends uvm_monitor
 * @brief Monitor class for capturing and analyzing Ethernet packets on TX path.
 *
 * This class listens to the `rgmii_vif` interface, reconstructs packets byte-by-byte
 * by detecting the start-of-frame using preamble and SFD, and pushes the resulting
 * `ethernet_seq_item` to the analysis port. It also calculates and reports throughput
 * statistics at the end of simulation.
 */
class ethernet_tx_monitor extends uvm_monitor;
  /// UVM factory registration macro
  `uvm_component_utils(ethernet_tx_monitor);

/// RGMII virtual interface
  virtual rgmii_if rgmii_vif;

  /// UVM analysis port to send collected items to subscribers (scoreboard)
  uvm_analysis_port #(ethernet_seq_item) item_collected_port;

  /// Transaction object to hold reconstructed packet
  ethernet_seq_item eth_pkt_collected;
  /// Start time for throughput calculation
  realtime start_time = -1;
  /// End time for throughput calculation
  realtime end_time;
  /// Total bytes transmitted
  int total_bytes;
  /// Duration of transmission in nanoseconds
  real duration_ns;
  /// Throughput in Mbps
  real tp_mbps;
  /// Packet counter
  int pkt_number;

  /**
   * @brief Constructor
   * @param name Name of the component
   * @param parent Parent component
   */
  function new(string name, uvm_component parent);
    super.new(name,parent);
    eth_pkt_collected = new();
    item_collected_port = new("item_collected_port",this);
  endfunction : new

  /**
   * @brief Build phase to fetch the RGMII interface from config DB.
   *        Fails fatally if interface is not set.
   */
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if(!uvm_config_db#(virtual rgmii_if)::get(this,"","rgmii_vif",rgmii_vif))
      `uvm_fatal("ETH_TX_MON","rgmii_vif cannot be found");
  endfunction : build_phase

  /**
   * @brief Run phase monitors the RGMII TX interface, validates and reconstructs Ethernet frames.
   */
  virtual task run_phase(uvm_phase phase);
    byte current_byte;
    bit valid_byte;
    // Byte stream
    byte byte_array[$];
    int byte_count = 0;

    forever begin
      @(posedge rgmii_vif.tx_ctl);
      /// wait for the preamble 7 times of 0x55
      repeat(ETH_HEADER_PREAMBLE)begin
        read_rgmii_byte(current_byte,valid_byte);
        if(current_byte != PREAMBLE && valid_byte)
        `uvm_fatal("ETH_TX_MON",$sformatf("Unexpected byte: %02X in the preamble",current_byte));
      end
      /// check the start frame delimiter
      read_rgmii_byte(current_byte,valid_byte);
      if(current_byte != SFD && valid_byte)
        `uvm_fatal("ETH_TX_MON",$sformatf("Unexpected byte: %02X in the SFD",current_byte));

      /// Two ways can be implemented:
      /// 1-) Convey preamble and SFD as well to the scoreboard and add these information
      /// to axis packet in the scoreboard because axis packet from driver does not include
      /// this part.
      /// 2-) These parts are already checked in here therefore delete for direct comparison
      /// in the scorebaord with the axis packet from the driver.
      byte_array.delete();
      byte_count = 0;

      /// Assign start time when there is first packet
      if(start_time <0)
        start_time = $realtime;
      /// New item per frame: the analysis FIFO stores handles, so reuse would alias queued frames
      eth_pkt_collected = ethernet_seq_item::type_id::create("eth_pkt_collected");
      /// Collect data as long as tx_ctl is high and store them in the byte_array
      while(rgmii_vif.tx_ctl)begin
        read_rgmii_byte(current_byte,valid_byte);
        if(valid_byte) begin
          byte_array.push_back(current_byte);
          byte_count++;
        end
      end
      /// The frame ends with its last byte, latency is measured until then
      eth_pkt_collected.end_time = $realtime;
      // If the collected array is at least a minimum size frame, construct the frame
      if(byte_array.size() >= MIN_PKT_LEN) begin
        /// dest Mac construction
        eth_pkt_collected.dest_mac = 0;
        for (int i = 0; i < DST_MAC_LEN; i++) begin
          eth_pkt_collected.dest_mac |= byte_array[i] << (BYTE_WIDTH * (DST_MAC_LEN - 1 - i));
        end
         
        /// source Mac construction
        eth_pkt_collected.src_mac = 'd0;
        for (int i = 0; i < SRC_MAC_LEN; i++) begin
          eth_pkt_collected.src_mac |= byte_array[DST_MAC_LEN + i] << (BYTE_WIDTH *
                                        (SRC_MAC_LEN - 1 - i));
        end
        /// eth type construction
        eth_pkt_collected.eth_type = {byte_array[HEADER_LEN-2], byte_array[HEADER_LEN-1]};
        /// payload construction
        eth_pkt_collected.data = new[byte_array.size() - (HEADER_LEN+FCS_LEN)];
        for(int i=HEADER_LEN; i < byte_array.size() - FCS_LEN; i++)
          eth_pkt_collected.data[i-HEADER_LEN] = byte_array[i];
        /// CRC construction
        eth_pkt_collected.crc = {byte_array[byte_array.size()-FCS_LEN+3],
                                 byte_array[byte_array.size()-FCS_LEN+2],
                                 byte_array[byte_array.size()-FCS_LEN+1],
                                 byte_array[byte_array.size()-FCS_LEN]};
        `uvm_info("ETH_TX_MON", $sformatf("%d th Packet captured: %d bytes..",pkt_number,
                                 byte_array.size()),
                  UVM_MEDIUM);
        /// Write into the analysis port
        item_collected_port.write(eth_pkt_collected);
        /// Sum up each payload for TP calculation
        total_bytes += eth_pkt_collected.data.size();
        pkt_number += 1;
      end
      else
        `uvm_info("ETH_TX_MON", $sformatf("Invalid packet captured: %d bytes..",byte_array.size()),
                  UVM_MEDIUM);
    end
  endtask : run_phase

  /**
   * @brief Reads one byte from RGMII interface using DDR (posedge + negedge) sampling.
   * @param data The 8-bit byte read
   * @param valid Indicates whether the byte was valid (tx_ctl high)
   */
  task automatic read_rgmii_byte(output byte data, output bit valid);
    bit [3:0] data_h;
    bit [3:0] data_l;

    @(posedge rgmii_vif.tx_clk);
      data_l = rgmii_vif.txd;
    @(negedge rgmii_vif.tx_clk);
      data_h = rgmii_vif.txd;

    valid = rgmii_vif.tx_ctl;
    data = {data_h, data_l};

  endtask

  /**
   * @brief Calculates and reports TX throughput at end of simulation.
   */
  function void report_phase(uvm_phase phase);
    end_time = $realtime;
    duration_ns = end_time - start_time;
    tp_mbps = (total_bytes * BITS_PER_BYTE) / duration_ns;
    `uvm_info("ETH_TX_MON",$sformatf("TX Throughput: %0.2f Mbps over %0.2f us",
              tp_mbps * MBPS_TO_MBPS_US, duration_ns / NS_TO_US), UVM_LOW);
  endfunction : report_phase

endclass : ethernet_tx_monitor

`endif

