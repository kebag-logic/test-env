/**
 * @file parameters.svh
* @brief Defines project-wide parameters such as AXI-Stream data width and byte size etc.
 *
 * This file contains configuration parameters including `axis_tdata_width`, where
 * 1 byte is defined as 8 bits. These constants are used throughout the UVM testbench
 * and DUT interface definitions to ensure consistency.
 *
 * @author Oguz Kahraman
 * @version 1.0
 * @date 2025-05-29
 * @copyright Kebag Logic
 */

`ifndef PARAMETERS_SVH
`define PARAMETERS_SVH

parameter int AXIS_TDATA_WIDTH = 64;
parameter int BYTE_WIDTH       = 8;
parameter int AXIS_WORD_BYTES = AXIS_TDATA_WIDTH / BYTE_WIDTH;
parameter int DEFAULT_IFG = 12;

`endif // PARAMETERS_SVH