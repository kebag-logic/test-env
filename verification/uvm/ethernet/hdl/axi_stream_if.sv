/**
 * @file axi_stream_if.sv
 * @brief AXI-Stream Interface Definition
 *
 * Defines a parameterized SystemVerilog interface for AXI-Stream protocol.
 * Includes modports for master and slave roles, and supports configurable widths
 * for `tdata`, `tuser`, `tdest`, and `tid` signals.
 *
 * Suitable for connecting streaming components in a modular and reusable way.
 * Used in UVM testbenches and RTL designs for AXI-Stream protocol compliance.
 *
 * @param TDATA Width of tdata signal
 * @param TUSER Width of tuser signal
 * @param TDEST Width of tdest signal
 * @param TID   Width of tid signal
 * 
 * @author Oguz Kahraman
 * @version 1.0
 * @date 2025-05-29
 * @copyright Kebag Logic
 */
`ifndef AXIS_INF_SV
`define AXIS_INF_SV
/**
 * @interface axi_stream_if
 * @brief Parameterized AXI-Stream interface with modports for master and slave.
 */
interface axi_stream_if #(
    parameter int TDATA = 64,
    parameter int TUSER = 1,
    parameter int TDEST = 1,
    parameter int TID = 1
);
    /// AXI-Stream clock
    logic aclk;
    /// Active-low reset
    logic aresetn;

    /// Data bus
    logic [TDATA-1:0] tdata;
    /// Byte qualifiers for tdata
    logic [TDATA/8-1:0] tkeep;
    /// Sideband signal
    logic [TUSER-1:0] tuser;
    /// Transaction ID
    logic [TID-1:0] tid;
    /// Destination ID
    logic [TDEST-1:0] tdest;
    /// Valid signal
    logic tvalid;
    /// Ready signal
    logic tready;
    /// End of packet signal
    logic tlast;

  /**
   * @modport master
   * @brief Signals driven by master
   */
    modport master (
        output tdata, tvalid, tlast, tuser, tid, tdest, tkeep,
        input  tready
    );

  /**
   * @modport slave
   * @brief Signals driven by slave
   */
    modport slave (
        input  tdata, tvalid, tlast, tuser, tid, tdest, tkeep,
        output tready
    );

endinterface

`endif // AXIS_INF_SV
