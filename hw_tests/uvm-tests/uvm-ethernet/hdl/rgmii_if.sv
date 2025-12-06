/**
 * @file rgmii_if.sv
 * @brief RGMII Interface Definition
 *
 * This file defines a SystemVerilog interface for Reduced Gigabit Media Independent Interface (RGMII).
 * It includes transmit and receive clocks, data, and control signals used in Ethernet communication.
 * Intended for connecting MAC and PHY in Ethernet designs.
 *
 * @author Oguz Kahraman
 * @version 1.0
 * @date 2025-05-29
 * @copyright Kebag Logic
 */

`ifndef RGMII_IF_SV
`define RGMII_IF_SV
/**
 * @interface rgmii_if
 * @brief Interface for RGMII (Reduced Gigabit Media Independent Interface).
 *
 * Provides TX and RX signals for Ethernet communication over RGMII.
 */
interface rgmii_if();
  /// Transmit clock
  logic tx_clk;
  /// 4-bit transmit data
  logic [3:0] txd;
  /// Transmit control signal
  logic tx_ctl;

  /// Receive clock
  logic rx_clk;
  /// 4-bit receive data
  logic [3:0] rxd;
  /// Receive control signal
  logic rx_ctl;

endinterface

`endif // RGMII_IF_SV
