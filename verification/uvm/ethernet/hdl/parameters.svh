/**
 * @file parameters.svh
 * @brief Defines project-wide parameters such as AXI-Stream data width, byte size, and fifo depths.
 *
 * This file contains global constants and parameters used across the UVM testbench and DUT interfaces.
 * It centralizes configuration to ensure consistency and ease of modification for things like data width,
 * byte width, interface gaps, and simulation timing.
 *
 * @details
 * The parameters defined here are intended to be included in all files requiring knowledge
 * of protocol widths, clocking strategies, and general environment setup.
 * 
 * - AXIS data width and byte width
 * - Clock period for RGMII and DDR
 * - FIFO depths
 * - Skew and delay modeling clock
 *
 * @note All widths are in bits unless otherwise specified.
 *
 * @author Oguz Kahraman
 * @version 1.0
 * @date 2025-05-29
 * @copyright Kebag Logic
 */

`ifndef PARAMETERS_SVH
`define PARAMETERS_SVH

/// AXI-Stream data width in bits
parameter int AXIS_TDATA_WIDTH = 64;
/// AXI-Stream user field width in bits
parameter int AXIS_TUSER_WIDTH = 1;
/// Number of bits in a byte
parameter int BYTE_WIDTH       = 8;
/// Floating point representation of bits per byte (for TP calculations)
parameter real BITS_PER_BYTE = 8.0;
/// Number of bytes in a single AXI word
parameter int AXIS_WORD_BYTES = AXIS_TDATA_WIDTH / BYTE_WIDTH;
/// Default Interframe Gap (IFG) in bytes
parameter int DEFAULT_IFG = 12;
/// RGMII TX/RX clock period in nanoseconds (125 MHz = 8 ns)
parameter int RGMII_CLK_PERIOD = 8;
/// DDR clock period
parameter int DDR_CLK_PERIOD = RGMII_CLK_PERIOD / 2;
/// Clock offset for 90° phase shift in nanoseconds
parameter int RGMII_90_DEGREE_OFFSET = RGMII_CLK_PERIOD / 4;
/// Nanoseconds to microseconds conversion (1000 ns = 1 us)
parameter real NS_TO_US = 1000.0;
/// Mbps to MB/us conversion (used in throughput calculations)
parameter real MBPS_TO_MBPS_US = 1000.0;
/// TX FIFO depth in number of words
parameter int TX_FIFO_DEPTH = 131072;
/// RX FIFO depth in number of words
parameter int RX_FIFO_DEPTH = 131072;
/// Maximum skew in ps for adding clock jitter randomly chosen (-/+) value
parameter int SKEW_MAX = 200;
/// Probability (percentage) of skew injection
parameter int SKEW_PROB = 10;

`endif // PARAMETERS_SVH