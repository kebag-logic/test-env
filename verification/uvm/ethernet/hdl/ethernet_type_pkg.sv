/**
 * @file ethernet_type_pkg.sv
 * @brief Ethernet Types and Constants Package
 *
 * This SystemVerilog package contains common enumerations and parameters used
 * across Ethernet simulation, verification, and modeling environments.
 *
 * It defines constants for Ethernet header formatting, MAC address lengths,
 * payload size boundaries, frame corruption, and default values used in traffic generation.
 *
 * @note Depends on `parameters.svh` for `BYTE_WIDTH` and other global definitions.
 *
 * @see parameters.svh
 * @author Oguz Kahraman
 * @version 1.0
 * @date 2025-05-29
 * @copyright Kebag Logic
 */

`ifndef ETHERNET_TYPE_PKG_SV
`define ETHERNET_TYPE_PKG_SV

`include "parameters.svh"
/**
 * @package ethernet_type_pkg
 * @brief Package for Ethernet types, constants, and defaults
 */
package ethernet_type_pkg;

  /**
   * @typedef malform_type_t
   * @brief Types of Ethernet frame malformation for negative testing.
   */
  typedef enum logic [2:0] {
    NO_MALFORM,
    MALFORM_HEADER,
    MALFORM_DATA,
    MALFORM_CRC,
    _MALFORM_TYPE_COUNT
  } malform_type_t;

  /// Minimum Ethernet frame length in bytes
  parameter int MIN_PKT_LEN = 64;
  /// Preamble length in bytes (0x55 pattern)
  parameter int ETH_HEADER_PREAMBLE=7;
  /// Start-of-frame delimiter length in bytes (0xD5)
  parameter int ETH_HEADER_SFD = 1;
  /// Start of header after preamble + SFD
  parameter int ETH_HEADER_START = ETH_HEADER_PREAMBLE + ETH_HEADER_SFD;
  /// Destination MAC address length in bytes
  parameter int DST_MAC_LEN = 6;
  /// Source MAC address length in bytes
  parameter int SRC_MAC_LEN = 6;
  /// EtherType field length in bytes
  parameter int ETH_TYPE_LEN = 2;
  /// Full header length (excluding preamble/SFD): DST + SRC + ETH_TYPE
  parameter int HEADER_LEN = DST_MAC_LEN + SRC_MAC_LEN + ETH_TYPE_LEN;
  /// Frame Check Sequence (CRC) length in bytes
  parameter int FCS_LEN = 4;
  /// Minimum allowed Ethernet payload size in bytes
  parameter int MIN_ETH_PAYLOAD = MIN_PKT_LEN - (HEADER_LEN + FCS_LEN);
  /// Maximum payload for standard Ethernet frames
  parameter int MAX_NORMAL_ETH_PAYLOAD = 1500;
  /// Maximum payload for jumbo frames
  parameter int MAX_JUMBO_FRAME_PAYLOAD = 9000;
  /// Extended payload limit used for "too long" test frames
  parameter int MAX_TOO_LONG_FRAME_PAYLOAD = 9500;
  /// Absolute max payload for stress testing
  parameter int MAX_ETH_PAYLOAD = 10000;
  /// Ethernet preamble byte pattern (0x55)
  parameter byte PREAMBLE = 8'h55;
  /// Ethernet start frame delimiter (0xD5)
  parameter byte SFD = 8'hD5;
  /// Length of data corruption payload used in malform test frames
  parameter int CORRUPTION_PAYLOAD_LEN = 5;

  /// Default destination MAC address
  parameter bit [DST_MAC_LEN * BYTE_WIDTH-1:0] DEFAULT_DEST_MAC = 48'hBEEFDEADBEEF;
  /// Default source MAC address
  parameter bit [SRC_MAC_LEN * BYTE_WIDTH-1:0] DEFAULT_SRC_MAC = 48'hCAFECAFECAFE;
  /// Default EtherType field value (IPv4)
  parameter bit [ETH_TYPE_LEN * BYTE_WIDTH-1:0] DEFAULT_ETH_TYPE = 16'h0800;

endpackage : ethernet_type_pkg

`endif // ETHERNET_TYPE_PKG_SV
