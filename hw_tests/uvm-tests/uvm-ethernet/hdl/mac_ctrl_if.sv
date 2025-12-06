/**
 * @file mac_ctrl_if.sv
 * @brief Interface definition for MAC control and status signals.
 *
 * This file defines the `mac_ctrl_if` SystemVerilog interface, used to interact with an Ethernet
 * MAC's control and status signals. It includes indicators for transmit and receive errors, FIFO
 * states, and configuration controls like TX/RX enable and inter-frame gap.
 *
 * @author Oguz Kahraman
 * @version 1.0
 * @date 2025-05-29
 * @copyright Kebag Logic
 */
`ifndef MAC_CTRL_IF_SV
`define MAC_CTRL_IF_SV
/**
 * @interface mac_ctrl_if
 * @brief Interface for MAC status and control signal communication.
 *
 * This interface is used to exchange control and status signals with the Ethernet MAC.
 * It contains:
 * - **Status signals** to observe transmit/receive errors and FIFO conditions.
 * - **Control signals** to configure MAC operation like speed and IFG.
 *
 * ### Status Signals:
 * - `tx_error_underflow`   : Transmit underflow error.
 * - `tx_fifo_overflow`     : Transmit FIFO overflow.
 * - `tx_fifo_bad_frame`    : Bad frame dropped in TX FIFO.
 * - `tx_fifo_good_frame`   : Valid frame sent from TX FIFO.
 * - `rx_error_bad_frame`   : RX error due to bad frame.
 * - `rx_error_bad_fcs`     : RX error due to bad FCS.
 * - `rx_fifo_overflow`     : Receive FIFO overflow.
 * - `rx_fifo_bad_frame`    : Bad frame in RX FIFO.
 * - `rx_fifo_good_frame`   : Good frame received in RX FIFO.
 * - `speed[1:0]`           : Operating speed {00:10M, 01:100M, 10:1G}.
 *
 * ### Control Signals:
 * - `cfg_ifg[7:0]`         : Inter-frame gap configuration.
 * - `cfg_tx_enable`        : Enable transmit datapath.
 * - `cfg_rx_enable`        : Enable receive datapath.
 *
 * @author Oguz Kahraman
 * @version 1.0
 * @date 2025-05-31
 * @copyright Kebag Logic
 */
interface mac_ctrl_if();

  // Status signals
  logic tx_error_underflow;
  logic tx_fifo_overflow;
  logic tx_fifo_bad_frame;
  logic tx_fifo_good_frame;
  logic rx_error_bad_frame;
  logic rx_error_bad_fcs;
  logic rx_fifo_overflow;
  logic rx_fifo_bad_frame;
  logic rx_fifo_good_frame;
  logic [1:0] speed;

  // Control signals
  logic [7:0] cfg_ifg;
  logic cfg_tx_enable;
  logic cfg_rx_enable;

endinterface

`endif // MAC_CTRL_IF_SV
