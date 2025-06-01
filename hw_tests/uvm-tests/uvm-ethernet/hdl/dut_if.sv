/**
 * @file dut_if.sv
 * @brief Interface for DUT control signals
 *
 * This file defines a minimal SystemVerilog interface for controlling
 * reset signals of the Device Under Test (DUT).
 *
 * Used in UVM testbenches to apply and release reset to the DUT.
 * Typically used by reset sequences and DUT wrappers.
 * 
 * @see reset_sequence
 * 
 * @author Oguz Kahraman
 * @version 1.0
 * @date 2025-05-29
 * @copyright Kebag Logic
 */
`ifndef DUT_IF_SV
`define DUT_IF_SV

/**
 * @interface dut_if
 * @brief Interface exposing DUT reset control signals.
 */
interface dut_if();

  /// Logic domain reset signal
  logic logic_rst;
  /// GTX (transceiver) reset signal
  logic gtx_rst;

endinterface

`endif // DUT_IF_SV