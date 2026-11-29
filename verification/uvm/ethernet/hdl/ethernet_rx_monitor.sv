/**
 * @file ethernet_rx_monitor.sv
 * @brief UVM monitor for receiving and analyzing AXI-Stream Ethernet frames.
 *
 * This monitor connects to a virtual AXI-Stream interface and captures Ethernet packets.
 * It extracts Ethernet frame fields such as destination MAC, source MAC, ethertype, and payload.
 * The monitor also reports performance metrics like throughput.
 *
 * @author Oguz Kahraman
 * @version 1.0
 * @date 2025-05-29
 * @copyright Kebag Logic
 */

`include "uvm_pkg.sv"
import uvm_pkg::*;
`include "ethernet_seq_item.sv"

`ifndef ETHERNET_RX_MONITOR_SV
`define ETHERNET_RX_MONITOR_SV

`include "parameters.svh"
`include "ethernet_type_pkg.sv"
import ethernet_type_pkg::*;

/**
 * @class ethernet_rx_monitor
 * @extends uvm_monitor
 * @brief UVM monitor to capture Ethernet packets over AXI-Stream.
 */
class ethernet_rx_monitor extends uvm_monitor;
  /// UVM registration macro
  `uvm_component_utils(ethernet_rx_monitor);

  /// Virtual interface for AXI-Stream
  virtual axi_stream_if axis_rx_vif;
  /// Analysis port for sending received packets
  uvm_analysis_port #(ethernet_seq_item) rx_ap;
  /// Timing and throughput tracking variables
  /// Start time is depending on first packet therefore initialize negative
  realtime start_time = -1;
  realtime end_time;
  int total_bytes;
  real duration_ns;
  real tp_mbps;

  /// Internal packet byte buffer
  byte unsigned data_buffer[$];

  /**
   * @brief Constructor
   * @param name Component name
   * @param parent Parent component
   */
  function new(string name, uvm_component parent);
    super.new(name,parent);
  endfunction : new

  /**
   * @brief Build phase: create analysis port and get interface from config DB
   */
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    rx_ap = new("rx_ap",this);
    if(!uvm_config_db #(virtual axi_stream_if)::get(this, "","axis_rx_vif", axis_rx_vif))
      `uvm_fatal("ETHERNET_RX_MON",{"Error to get virtual interface :",get_full_name(),".vif"});
  endfunction : build_phase;

  /**
   * @brief Run phase: sample AXI-Stream bus on valid and ready assertions
   */
  task run_phase(uvm_phase phase);
    forever begin
      @(posedge axis_rx_vif.aclk)
      if(axis_rx_vif.tready && axis_rx_vif.tvalid)begin
        capture_axis_word(axis_rx_vif.tdata, axis_rx_vif.tkeep, axis_rx_vif.tlast);
      end
    end
  endtask : run_phase

  /**
   * @brief Capture AXI-Stream beat and push bytes to internal buffer
   * @param tdata 64-bit AXI data word
   * @param tkeep Byte qualifiers for valid bytes
   * @param tlast End of frame indicator
   */
  task automatic capture_axis_word(bit [AXIS_TDATA_WIDTH-1:0] tdata,
                                   bit [AXIS_WORD_BYTES-1:0] tkeep,
                                   bit tlast);
    for(int i=0; i<AXIS_WORD_BYTES; i++)begin
      if(tkeep[i])
        data_buffer.push_back(tdata[i*BYTE_WIDTH+:BYTE_WIDTH]);
    end

    if(tlast)begin
      if (data_buffer.size() >= HEADER_LEN + MIN_ETH_PAYLOAD) begin
        ethernet_seq_item pkt;
        pkt = ethernet_seq_item::type_id::create("pkt");
      
        /// Extract destination MAC
        pkt.dest_mac = 'd0;
        for (int i = 0; i < DST_MAC_LEN; i++) begin
          pkt.dest_mac |= data_buffer[i] << (BYTE_WIDTH * (DST_MAC_LEN - 1 - i));
        end

        /// Start time is depending on first packet
        if(start_time <0)
          start_time = $realtime;
        /// TLAST is asserted so pkt end time can be captured in order to calculate latency.
        pkt.end_time = $realtime;

        /// Extract source MAC
        pkt.src_mac = 'd0;
        for (int i = 0; i < SRC_MAC_LEN; i++) begin
          pkt.src_mac |= data_buffer[DST_MAC_LEN + i] << (BYTE_WIDTH * (SRC_MAC_LEN - 1 - i));
        end

        /// Extract ethertype
        pkt.eth_type = { data_buffer[HEADER_LEN-2], data_buffer[HEADER_LEN-1] };

        /// Extract payload
        pkt.data = new[data_buffer.size()-HEADER_LEN];
        for (int i = 0; i < data_buffer.size()-HEADER_LEN; i++) begin
          pkt.data[i] = data_buffer[i+HEADER_LEN];
        end
        `uvm_info("ETH_RX_MON", $sformatf("Packet captured: %d bytes..",data_buffer.size()),
                  UVM_MEDIUM);
        /// Write into analysis port to direct comparison.
        rx_ap.write(pkt);
        /// For throughput calculation
        total_bytes += pkt.data.size();
      end
      else begin
        `uvm_error("ETH_RX_MON", $sformatf("AXIS packet too small: only %0d bytes",
                  data_buffer.size()));
      end
      /// Reset for next cycle.
      data_buffer.delete();
    end
  endtask

  /**
   * @brief Report phase: print throughput and duration statistics
   */
  function void report_phase(uvm_phase phase);
    end_time = $realtime;
    /// The time interval between first packet and the end of simulation
    duration_ns = end_time - start_time;
    /// Calculate TP
    tp_mbps = (total_bytes * BITS_PER_BYTE) / duration_ns;
    /// Report TP over the time interval
    `uvm_info("ETH_RX_MON",$sformatf("RX Throughput: %0.2f Mbps over %0.2f us",
              tp_mbps * MBPS_TO_MBPS_US, duration_ns / NS_TO_US), UVM_LOW);
  endfunction : report_phase

endclass : ethernet_rx_monitor

`endif // ETHERNET_RX_MONITOR_SV
