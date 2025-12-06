/**
 * @file ethernet_rgmii_driver.sv
 * @brief UVM driver class for transmitting Ethernet frames over RGMII.
 *
 * This driver takes `ethernet_seq_item` transactions and drives them as
 * Ethernet frames over a virtual RGMII interface. It supports:
 * - Frame construction with preamble, SFD, header, payload, and CRC.
 * - Random corruption of header, payload, or CRC to simulate malformed frames.
 * - Parameterized fields for easy extension (MAC length, header size, etc.).
 * - Timing-accurate nibble-wise transmission for RGMII simulation.
 * - Inter-Frame Gap (IFG) handling through a control interface.
 *
 * For each frame:
 * - Preamble and SFD are added.
 * - Header, payload, and CRC are appended.
 * - Malformation is injected if requested.
 * - Frame is sent using nibble pairs on both clock edges.
 * - Raw frame (with original CRC removed) is written to an analysis port.
 *
 * @author Oguz Kahraman
 * @version 1.0
 * @date 2025-05-29
 * @copyright Kebag Logic
 */

`ifndef ETHERNET_RGMII_DRIVER_SV
`define ETHERNET_RGMII_DRIVER_SV

`include "ethernet_type_pkg.sv"
`include "parameters.svh"
import ethernet_type_pkg::*;

/**
 * @class ethernet_rgmii_driver
 * @extends uvm_driver
 * @brief UVM driver class for transmitting Ethernet frames via RGMII interface.
 *
 * This driver serializes an `ethernet_seq_item` into an RGMII-compatible format,
 * with support for injecting malformed frames at header, payload, or CRC level.
 *
 * Features:
 * - Handles preamble and SFD insertion
 * - Handles CRC and IFG insertion
 * - Supports malformed frame injection (header, data, CRC)
 * - Drives each byte as two nibbles on rising/falling edges
 */
class ethernet_rgmii_driver extends uvm_driver #(ethernet_seq_item);
  /// UVM factory registration macro
  `uvm_component_utils(ethernet_rgmii_driver)

  /// Analysis port to send the packet with CRC removed (used by scoreboard).
  uvm_analysis_port #(ethernet_seq_item) raw_crc_pkt_ap;
  /// Virtual interfaces to access RGMII and MAC control signals.
  virtual rgmii_if rgmii_vif;
  virtual mac_ctrl_if mac_ctrl_vif;
  /// Inter-frame gap (IFG) value fetched from MAC config.
  int cfg_ifg_val;
  /// Transaction items
  ethernet_seq_item item;
  ethernet_seq_item crc_removed_item;
  byte frame[$];
  /// Malformed injection control
  malform_type_t malformed_type;
  int malform_place;

  /**
   * @brief Constructor
   * @param name Component instance name
   * @param parent Parent UVM component
   */
  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

   /**
   * @brief UVM build phase. Gets virtual interfaces and instantiates analysis port.
   */
  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    raw_crc_pkt_ap = new("raw_crc_pkt_ap", this);
    if (!uvm_config_db#(virtual rgmii_if)::get(this, "", "rgmii_vif", rgmii_vif))
      `uvm_fatal("ETH_RGMII_DRIVER", {"Error to get virtual interface :",get_full_name(),".vif"});
    if(!uvm_config_db #(virtual mac_ctrl_if)::get(this, "","mac_ctrl_vif", mac_ctrl_vif))
      `uvm_fatal("ETH_RGMII_DRIVER",{"Error to get virtual interface :",get_full_name(),".vif"});
  endfunction

  /**
   * @brief UVM run phase. Drives Ethernet frames byte-by-byte over RGMII.
   */
  task run_phase(uvm_phase phase);
  forever begin
    seq_item_port.get_next_item(item);
    /// Monitor will receive the packet in AXIS interface without CRC info therefore clone the item
    /// and remove the CRC for direct comparison.
    $cast(crc_removed_item, item.clone());
    crc_removed_item.crc = 'd0;
    `uvm_info("ETH_RGMII_DRIVER", $sformatf("Driving Ethernet frame on RGMII, Frame: %s",
                item.convert2string()), UVM_HIGH);

    /// Check if the malformation is requested if yes chose randomly malformation place over
    /// Ethernet_headers, payload or CRC
    if(item.is_malformed) begin
      malform_place = $urandom_range(1,_MALFORM_TYPE_COUNT-1);
    end
    else begin
      malform_place = NO_MALFORM;
    end

    /// Add preamble
    repeat(ETH_HEADER_PREAMBLE)begin
      frame.push_back(PREAMBLE);
    end
    /// Add SFD
    frame.push_back(SFD);

    /// Append Destination MAC
    for (int i = 0; i < DST_MAC_LEN; i++) begin
      byte data = (item.dest_mac >> (((DST_MAC_LEN*BYTE_WIDTH) - BYTE_WIDTH) - i*BYTE_WIDTH))
                  & 8'hFF;
      frame.push_back(data);
    end

    // Append Source MAC
    for (int i = 0; i < SRC_MAC_LEN; i++) begin
      byte data =(item.src_mac >> (((SRC_MAC_LEN*BYTE_WIDTH) - BYTE_WIDTH) - i*BYTE_WIDTH))
                  & 8'hFF;
      frame.push_back(data);
    end

    /// Append EtherType
    for (int i = 0; i < ETH_TYPE_LEN; i++) begin
      byte data = (item.eth_type >> (((ETH_TYPE_LEN*BYTE_WIDTH) - BYTE_WIDTH) - i*BYTE_WIDTH))
                  & 8'hFF;
      frame.push_back(data);
    end

    /// Append Payload
    foreach (item.data[i])
      frame.push_back(item.data[i]);

    // Append CRC
    for (int i = 0; i < FCS_LEN; i++)begin
      byte data = item.crc >> (i * BYTE_WIDTH) & 8'hFF;
      frame.push_back(data);
    end

    /// Apply corruption depending on randomly chosen place
    if(malform_place != NO_MALFORM)begin
      case(malform_place)
        MALFORM_HEADER: corrupt_header();
        MALFORM_DATA: corrupt_data();
        MALFORM_CRC: corrupt_crc();
        default : ;
      endcase
    end

    /// Drive each byte as two nibbles (high on rising, low on falling)
    foreach (frame[i]) begin
      byte b = frame[i];
      /// The simulation time is registered for the first word in order to calculate latency.
      if(i == 0)
        crc_removed_item.start_time = $realtime;
      drive_nibble_pair(b[7:4], b[3:0]);
    end

    /// Final idle cycle
    #RGMII_90_DEGREE_OFFSET;
    rgmii_vif.rxd    <= 4'h0;
    rgmii_vif.rx_ctl  <= 1'b0;

    /// Insert IFG to start new frame
    cfg_ifg_val = mac_ctrl_vif.cfg_ifg;
    repeat(cfg_ifg_val)
      @(posedge rgmii_vif.rx_clk);

    /// If the packet does not have malformation, write it to the analysis port for comparison.
    /// If there is malformation do not write since it will be discarded in the DUT.
    if(malform_place == NO_MALFORM)
      raw_crc_pkt_ap.write(crc_removed_item);
    /// Sequnce item completed reseted frame byte-stream
    seq_item_port.item_done();
    frame = {};
  end
endtask

/**
 * @brief Drive high and low nibble on alternate RGMII edges.
 * @param high_nibble Upper 4 bits of byte
 * @param low_nibble  Lower 4 bits of byte
 */
task automatic drive_nibble_pair(logic [3:0] high_nibble, logic [3:0] low_nibble);

  #RGMII_90_DEGREE_OFFSET;
  rgmii_vif.rxd    <= low_nibble;
  rgmii_vif.rx_ctl  <= 1'b1;
  @(posedge rgmii_vif.rx_clk);

  #RGMII_90_DEGREE_OFFSET;
  rgmii_vif.rxd    <= high_nibble;
  rgmii_vif.rx_ctl  <= 1'b1;
  @(negedge rgmii_vif.rx_clk);

endtask

/**
 * @brief Corrupts bytes in the Ethernet header region.
 */
function void corrupt_header();
  corrupt_bytes(ETH_HEADER_START, HEADER_LEN);
endfunction

/**
 * @brief Corrupts bytes in the Ethernet payload.
 */
function void corrupt_data();
  int payload_start = ETH_HEADER_START + HEADER_LEN;
  int payload_len = frame.size() - (payload_start + FCS_LEN);
  if (payload_len > 0) begin
    int start = payload_start + $urandom_range(0, payload_len-1);
    /// Corrupt payload the selected number of bytes
    corrupt_bytes(start, CORRUPTION_PAYLOAD_LEN);
  end
endfunction
/**
 * @brief Corrupts the last 4 bytes (FCS/CRC) of the frame.
 */
function void corrupt_crc();
  if (frame.size() >= FCS_LEN)
    corrupt_bytes(frame.size() - FCS_LEN, FCS_LEN);
endfunction

/**
 * @brief Applies XOR-based corruption to a range of bytes.
 * @param start_idx Starting index in frame array
 * @param num_bytes Number of bytes to corrupt
 */
function void corrupt_bytes(int start_idx, int num_bytes);
  for (int i = 0; i < num_bytes; i++) begin
    if ((start_idx + i) < frame.size()) begin
      byte rand_val = $urandom_range(1, 255);
      frame[start_idx + i] ^= rand_val;
    end
  end
endfunction

endclass : ethernet_rgmii_driver

`endif // ETHERNET_RGMII_DRIVER_SV
