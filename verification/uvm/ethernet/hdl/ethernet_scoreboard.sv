/**
 * @file ethernet_scoreboard.sv
 * @brief Scoreboard for comparing expected and actual Ethernet packets.
 *
 * This file implements a UVM scoreboard that receives expected Ethernet packets
 * from the driver and actual packets from the monitor. It compares them field by field,
 * drops malformed packets, calculates latency, and tracks when the expected number
 * of packets have been received.
 *
 * @author Oguz Kahraman
 * @version 1.0
 * @date 2025-05-29
 * @copyright Kebag Logic
 */

`ifndef ETHERNET_SCOREBOARD_SV
`define ETHERNET_SCOREBOARD_SV
`include "parameters.svh"
/**
 * @class ethernet_scoreboard
 * @extends uvm_scoreboard
 * @brief UVM scoreboard for Ethernet packet checking and latency measurement.
 *
 * This scoreboard receives Ethernet sequence items via TLM FIFOs, compares the
 * actual and expected packets, logs mismatches, and calculates packet latency.
 */
class ethernet_scoreboard extends  uvm_scoreboard;
  /// UVM factory registration macro
  `uvm_component_utils(ethernet_scoreboard);

  /// FIFO receiving expected packets from the driver
  uvm_tlm_analysis_fifo #(ethernet_seq_item) expected_fifo;
  /// FIFO receiving actual packets from the monitor
  uvm_tlm_analysis_fifo #(ethernet_seq_item) actual_fifo;

  /// Measured latency per packet (in nanoseconds)
  realtime latency;

  /// Number of packets so far
  int unsigned pkt_counter = 0;
  /// Number of expected packets
  int unsigned expected_pkt_count = 0;
  /// Event triggered when all expected packets are received
  uvm_event pkt_received_event;
  /// Set while an expected packet has been taken and its actual packet is awaited
  bit waiting_for_actual = 0;

  /**
   * @brief Constructor
   * @param name Name of the component
   * @param parent Parent component handle
   */
  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction : new

  /**
   * @brief UVM build phase — initializes FIFOs and event
   * @param phase Current phase
   */
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    expected_fifo = new("expected_fifo", this);
    actual_fifo = new("actual_fifo",this);
    pkt_received_event = new("pkt_received_event");
  endfunction : build_phase

  /**
   * @brief UVM run phase — main scoreboard loop that compares packets
   * @param phase Current phase
   */
  task run_phase(uvm_phase phase);
    ethernet_seq_item exp_item;
    ethernet_seq_item act_item;

    forever begin

      expected_fifo.get(exp_item);

      /// Drop CRC errors or malformed packets
      if (!is_valid_frame(exp_item)) begin
        `uvm_warning("ETH_SCRBRD", $sformatf("Dropped invalid frame: %s",
                    exp_item.convert2string()));
        continue;
      end

      waiting_for_actual = 1;
      actual_fifo.get(act_item);
      waiting_for_actual = 0;

      /// Compare the expected and actual items
      if (!compare_items(exp_item, act_item)) begin
        `uvm_error("ETH_SCRBRD", $sformatf("Mismatch!\nExpected: %s\nActual: %s",
                    exp_item.convert2string(), act_item.convert2string()));
      end else begin
        `uvm_info("ETH_SCRBRD", "Packet match!", UVM_MEDIUM);
      end
      /// Latency calculation
      latency = act_item.end_time - exp_item.start_time;
      if(latency > 0)
        `uvm_info("ETH_SCRBRD",$sformatf("Latency of packet is %0.2f us ",
                  latency / NS_TO_US),UVM_MEDIUM);
      /// Packet counting and event triggering
      pkt_counter++;
      if (pkt_counter >= expected_pkt_count && expected_pkt_count > 0) begin
        `uvm_info("ETH_SCRBRD", $sformatf("Received all %0d packets", expected_pkt_count), UVM_LOW)
        pkt_received_event.trigger();
        pkt_counter = 0; // reset for next test block
        expected_pkt_count = 0;
      end
    end
  endtask : run_phase

  /**
   * @brief Returns 1 when no packet is queued or awaiting comparison
   */
  function bit is_idle();
    return !waiting_for_actual && expected_fifo.is_empty() && actual_fifo.is_empty();
  endfunction : is_idle

  /**
   * @brief UVM check phase — flags packets that were never compared
   *
   * Expected packets left over mean the DUT dropped frames; actual packets left over mean the
   * DUT produced frames that were not expected.
   * @param phase Current phase
   */
  function void check_phase(uvm_phase phase);
    super.check_phase(phase);
    if (waiting_for_actual || !expected_fifo.is_empty())
      `uvm_error("ETH_SCRBRD", $sformatf("%0d expected packet(s) never received",
                 expected_fifo.used() + waiting_for_actual))
    if (!actual_fifo.is_empty())
      `uvm_error("ETH_SCRBRD", $sformatf("%0d unexpected packet(s) received",
                 actual_fifo.used()))
  endfunction : check_phase

  /**
   * @brief Checks whether the given Ethernet frame is valid
   * @param item Ethernet sequence item
   * @return 1 if valid, 0 if malformed
   */
  function bit is_valid_frame(ethernet_seq_item item);
    if (item.data.size() > MAX_ETH_PAYLOAD || item.data.size() < MIN_ETH_PAYLOAD)
      return 0;
    else
      return 1;
  endfunction

  /**
   * @brief Compares two Ethernet sequence items
   * @param exp Expected item
   * @param act Actual item
   * @return 1 if they match, 0 if any field mismatches
   */
  function bit compare_items(ethernet_seq_item exp, ethernet_seq_item act);
    /// Compare the fields of the two ethernet_seq_item objects
    if (exp.dest_mac != act.dest_mac) return 0;
    if (exp.src_mac != act.src_mac) return 0;
    if (exp.eth_type != act.eth_type) return 0;
    if (exp.data.size() != act.data.size()) return 0;

    /// Compare each byte of the data array
    foreach (exp.data[i]) begin
      if (exp.data[i] != act.data[i]) begin
        return 0;
      end
    end
    if (exp.crc != act.crc) return 0;

    return 1;

endfunction : compare_items

endclass : ethernet_scoreboard

`endif
