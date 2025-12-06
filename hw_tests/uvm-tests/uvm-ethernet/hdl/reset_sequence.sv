/**
 * @file reset_sequence.sv
 * @brief UVM sequence to apply reset to the DUT
 *
 * This file defines a UVM sequence that drives the reset signals to the DUT
 * via a virtual interface. It sets the `logic_rst` and `gtx_rst` signals high
 * for a fixed duration, then deasserts them. Useful for inter-test or mid-test resets.
 *
 * Can be used to verify that the DUT recovers correctly from a reset.
 *
 * @author Oguz Kahraman
 * @version 1.0
 * @date 2025-05-29
 * @copyright Kebag Logic
 */
`ifndef RESET_SEQUENCE_SV
`define RESET_SEQUENCE_SV
 /**
  * @class reset_sequence
  * @extends uvm_sequence
  * @brief UVM sequence that performs a synchronous reset on the DUT.
  *
  * This sequence gets the virtual interface to the DUT and asserts
  * the reset signals for a short time, then deasserts them.
  * Useful for initializing or injecting a mid-test reset condition.
  */
class reset_sequence extends uvm_sequence #(uvm_sequence_item);
  /// UVM factory registration macro
  `uvm_object_utils(reset_sequence);

  /// Virtual interface handle to DUT reset lines
  virtual dut_if vif;

  /**
   * @brief Constructor
   * @param name Name of the sequence instance
   *
   * Attempts to fetch the virtual interface from the config DB.
   */
  function new(string name = "reset_sequence");
    super.new();
    if(!uvm_config_db #(virtual dut_if)::get(null, "","dut_if", vif))
      `uvm_fatal("RESET_SEQ",{"Error to get virtual interface :",get_full_name(),".vif"});
  endfunction : new

  /**
   * @brief Main reset logic: assert and deassert reset signals
   */
  virtual task body();
    `uvm_info("RESET_SEQ", "Applying reset", UVM_MEDIUM);
    #1us;
    vif.logic_rst = 1;
    vif.gtx_rst = 1;
    #100ns;
    vif.logic_rst = 0;
    vif.gtx_rst = 0;
    #1us;
    `uvm_info("RESET_SEQ", "Reset deasserted", UVM_MEDIUM);
  endtask : body
endclass

`endif // RESET_SEQUENCE_SV
