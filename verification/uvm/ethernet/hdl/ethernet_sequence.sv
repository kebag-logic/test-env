/**
 * @file ethernet_sequence.sv
 * @brief UVM sequence class for generating Ethernet packets.
 *
 * This class implements a UVM sequence that generates randomized Ethernet frames using
 * the `ethernet_seq_item`. It supports normal, jumbo, malformed, and invalid frame generation.
 * The CRC is computed over the Ethernet frame contents (excluding the FCS itself) according 
 * to the IEEE 802.3 standard using a software model.
 *
 * Key Features:
 * - Random payloads and predefined MAC Addresses and EthernetType
 * - Support for jumbo and malformed frames
 * - Automatic CRC32 calculation using a bitwise algorithm
 *
 * @author Oguz Kahraman
 * @version 1.0
 * @date 2025-05-29
 * @copyright Kebag Logic
 */
`ifndef ETHERNET_SEQUENCE_SV
`define ETHERNET_SEQUENCE_SV

`include "ethernet_type_pkg.sv"
import ethernet_type_pkg::*;

/**
 * @class ethernet_sequence
 * @extends uvm_sequence
 * @brief UVM sequence for generating Ethernet frames with options for jumbo, malformed, or invalid frames.
 *
 * This sequence generates `ethernet_seq_item` objects with randomized payloads and calculates CRC over
 * the Ethernet header and payload according to the IEEE 802.3 standard.
 */
class ethernet_sequence extends uvm_sequence #(ethernet_seq_item);
  `uvm_object_utils(ethernet_sequence);

  /// Number of packets to generate
  int num_pkt = 1;
  /// Enable jumbo frame generation
  bit is_jumbo = 0;
   /// Mark frame as invalid (payload <46 or >9000)
  bit is_invalid_frame = 0;
   /// Mark frame as malformed (header, payload, or CRC)
  bit is_malformed = 0;
  /// Compute the CRC over the payload zero padded to MIN_ETH_PAYLOAD (TX path, the DUT pads).
  /// Clear it for frames sent on the wire as they are (RX path), so a runt keeps a valid FCS.
  bit pad_crc_payload = 1;
  /// Payload used for CRC computation, extended to at least MIN_ETH_PAYLOAD
  bit [BYTE_WIDTH-1:0] crc_payload[];
  /// Length of randomized payload
  int payload_len;

  /**
   * @brief Constructor
   * @param name Name of the sequence
   */
  function new(string name = "ethernet_sequence");
    super.new(name);
  endfunction : new

  /**
   * @brief Main task that generates Ethernet packets and computes CRCs.
   */
  virtual task body();
    ethernet_seq_item pkt;
    for(int i=0; i < num_pkt; i++)begin
      pkt = ethernet_seq_item::type_id::create("pkt");

      /// Filling the packet fields
      pkt.dest_mac = DEFAULT_DEST_MAC;
      pkt.src_mac = DEFAULT_SRC_MAC;
      pkt.eth_type = DEFAULT_ETH_TYPE;
      /// Controlling the frame type from the test and conveying to the seq_item generation
      pkt.is_jumbo = is_jumbo;
      pkt.is_invalid_frame = is_invalid_frame;
      pkt.is_malformed = is_malformed;
      /// Randomize payload length and content
      if (!pkt.randomize()) begin
        `uvm_error("ETH_SEQ", "Randomization failed for ethernet_seq_item")
      end

      /// Prepare payload for CRC calculation
      payload_len = pkt.data.size();
      /// If the packet's payload less than 46, DUT should add zero padding and CRC calculation is
      /// affected therefore it needs to be taken care of here to match direct comparison in score-
      /// board to get correct expected CRC.
      crc_payload = new[(payload_len > MIN_ETH_PAYLOAD || !pad_crc_payload) ? payload_len :
                        MIN_ETH_PAYLOAD];
      for (int i = 0; i < payload_len; i++) begin
        crc_payload[i] = pkt.data[i];
      end

      /// Zero pad for CRC calculation, these pad will not affect on the seq_item
      for (int j = payload_len; j < crc_payload.size(); j++) begin
        crc_payload[j] = 8'h00;
      end

      /// Compute CRC
      pkt.crc = calculate_crc(pkt.dest_mac, pkt.src_mac,
                              pkt.eth_type, crc_payload);

      `uvm_info("ETH_SEQ", $sformatf("Randomized packet no: %0d and packet:\n%s", 
                i+1,pkt.convert2string()), UVM_HIGH);

      start_item(pkt);
      finish_item(pkt);
    end
  endtask : body

    /**
   * @brief Computes the CRC32 of the Ethernet frame header + payload using IEEE 802.3 polynomial.
   * 
   * @param dest_mac Destination MAC address
   * @param src_mac Source MAC address
   * @param eth_type Ethernet Type field
   * @param data Payload (must be at least MIN_ETH_PAYLOAD)
   * @return 32-bit CRC value
   */
  function automatic [(FCS_LEN*BYTE_WIDTH)-1:0] calculate_crc(
    bit [DST_MAC_LEN * BYTE_WIDTH-1:0] dest_mac,
    bit [SRC_MAC_LEN * BYTE_WIDTH-1:0] src_mac,
    bit [ETH_TYPE_LEN * BYTE_WIDTH-1:0] eth_type,
    bit [BYTE_WIDTH-1:0] data[]
  );
    bit [(FCS_LEN*BYTE_WIDTH)-1:0] crc_val = 32'hFFFFFFFF;

    // Create flat byte stream
    byte full_packet[$];

    /// Append dest MAC
    for (int i = 0; i < DST_MAC_LEN; i++) begin
      byte data = (dest_mac >> (((DST_MAC_LEN*BYTE_WIDTH) - BYTE_WIDTH) - i*BYTE_WIDTH)) & 8'hFF;
      full_packet.push_back(data);
    end

    /// Append src MAC
    for (int i = 0; i < SRC_MAC_LEN; i++) begin
        byte data = (src_mac >> (((SRC_MAC_LEN*BYTE_WIDTH) - BYTE_WIDTH) - i*BYTE_WIDTH)) & 8'hFF;
        full_packet.push_back(data);
    end

    /// Append eth_type (16-bit)
    for (int i = 0; i < ETH_TYPE_LEN; i++) begin
      byte data = (eth_type >> (((ETH_TYPE_LEN*BYTE_WIDTH) - BYTE_WIDTH) - i*BYTE_WIDTH))& 8'hFF;
      full_packet.push_back(data);
    end

    // Append payload
    foreach (data[i]) begin
        full_packet.push_back(data[i]);
    end

    // CRC calculation over flat stream
    foreach (full_packet[i]) begin
        crc_val = crc(crc_val, full_packet[i]);
    end

    return ~crc_val;
  endfunction : calculate_crc

// CRC calculation function

// CRC-32 (IEEE 802.3) bitwise calculation function
// Polynomial: 0xEDB88320 (reversed)
// Based on: https://bues.ch/h/crcgen

/**
 * @brief CRC32 implementation using standard polynomial (IEEE 802.3, reflected input/output).
 * 
 * @param crcIn Current CRC state
 * @param data Next byte of input data
 * @return Updated CRC
 */
function automatic [(FCS_LEN*BYTE_WIDTH)-1:0] crc;
input [(FCS_LEN*BYTE_WIDTH)-1:0] crcIn;
input [BYTE_WIDTH-1:0] data;
begin
crc[0] = crcIn[2] ^ crcIn[8] ^ data[2];
crc[1] = crcIn[0] ^ crcIn[3] ^ crcIn[9] ^ data[0] ^ data[3];
crc[2] = crcIn[0] ^ crcIn[1] ^ crcIn[4] ^ crcIn[10] ^ data[0] ^ data[1] ^ data[4];
crc[3] = crcIn[1] ^ crcIn[2] ^ crcIn[5] ^ crcIn[11] ^ data[1] ^ data[2] ^ data[5];
crc[4] = crcIn[0] ^ crcIn[2] ^ crcIn[3] ^ crcIn[6] ^ crcIn[12] ^ data[0] ^ data[2] ^ data[3] ^
       data[6];
crc[5] = crcIn[1] ^ crcIn[3] ^ crcIn[4] ^ crcIn[7] ^ crcIn[13] ^ data[1] ^ data[3] ^ data[4] ^
       data[7];
crc[6] = crcIn[4] ^ crcIn[5] ^ crcIn[14] ^ data[4] ^ data[5];
crc[7] = crcIn[0] ^ crcIn[5] ^ crcIn[6] ^ crcIn[15] ^ data[0] ^ data[5] ^ data[6];
crc[8] = crcIn[1] ^ crcIn[6] ^ crcIn[7] ^ crcIn[16] ^ data[1] ^ data[6] ^ data[7];
crc[9] = crcIn[7] ^ crcIn[17] ^ data[7];
crc[10] = crcIn[2] ^ crcIn[18] ^ data[2];
crc[11] = crcIn[3] ^ crcIn[19] ^ data[3];
crc[12] = crcIn[0] ^ crcIn[4] ^ crcIn[20] ^ data[0] ^ data[4];
crc[13] = crcIn[0] ^ crcIn[1] ^ crcIn[5] ^ crcIn[21] ^ data[0] ^ data[1] ^ data[5];
crc[14] = crcIn[1] ^ crcIn[2] ^ crcIn[6] ^ crcIn[22] ^ data[1] ^ data[2] ^ data[6];
crc[15] = crcIn[2] ^ crcIn[3] ^ crcIn[7] ^ crcIn[23] ^ data[2] ^ data[3] ^ data[7];
crc[16] = crcIn[0] ^ crcIn[2] ^ crcIn[3] ^ crcIn[4] ^ crcIn[24] ^ data[0] ^ data[2] ^ data[3] ^
        data[4];
crc[17] = crcIn[0] ^ crcIn[1] ^ crcIn[3] ^ crcIn[4] ^ crcIn[5] ^ crcIn[25] ^ data[0] ^ data[1] ^
        data[3] ^ data[4] ^ data[5];
crc[18] = crcIn[0] ^ crcIn[1] ^ crcIn[2] ^ crcIn[4] ^ crcIn[5] ^ crcIn[6] ^ crcIn[26] ^ data[0] ^
        data[1] ^ data[2] ^ data[4] ^ data[5] ^ data[6];
crc[19] = crcIn[1] ^ crcIn[2] ^ crcIn[3] ^ crcIn[5] ^ crcIn[6] ^ crcIn[7] ^ crcIn[27] ^ data[1] ^
        data[2] ^ data[3] ^ data[5] ^ data[6] ^ data[7];
crc[20] = crcIn[3] ^ crcIn[4] ^ crcIn[6] ^ crcIn[7] ^ crcIn[28] ^ data[3] ^ data[4] ^ data[6] ^
        data[7];
crc[21] = crcIn[2] ^ crcIn[4] ^ crcIn[5] ^ crcIn[7] ^ crcIn[29] ^ data[2] ^ data[4] ^ data[5] ^
        data[7];
crc[22] = crcIn[2] ^ crcIn[3] ^ crcIn[5] ^ crcIn[6] ^ crcIn[30] ^ data[2] ^ data[3] ^ data[5] ^
        data[6];
crc[23] = crcIn[3] ^ crcIn[4] ^ crcIn[6] ^ crcIn[7] ^ crcIn[31] ^ data[3] ^ data[4] ^ data[6] ^
        data[7];
crc[24] = crcIn[0] ^ crcIn[2] ^ crcIn[4] ^ crcIn[5] ^ crcIn[7] ^ data[0] ^ data[2] ^ data[4] ^
        data[5] ^ data[7];
crc[25] = crcIn[0] ^ crcIn[1] ^ crcIn[2] ^ crcIn[3] ^ crcIn[5] ^ crcIn[6] ^ data[0] ^ data[1] ^
        data[2] ^ data[3] ^ data[5] ^ data[6];
crc[26] = crcIn[0] ^ crcIn[1] ^ crcIn[2] ^ crcIn[3] ^ crcIn[4] ^ crcIn[6] ^ crcIn[7] ^ data[0] ^
        data[1] ^ data[2] ^ data[3] ^ data[4] ^ data[6] ^ data[7];
crc[27] = crcIn[1] ^ crcIn[3] ^ crcIn[4] ^ crcIn[5] ^ crcIn[7] ^ data[1] ^ data[3] ^ data[4] ^
        data[5] ^ data[7];
crc[28] = crcIn[0] ^ crcIn[4] ^ crcIn[5] ^ crcIn[6] ^ data[0] ^ data[4] ^ data[5] ^ data[6];
crc[29] = crcIn[0] ^ crcIn[1] ^ crcIn[5] ^ crcIn[6] ^ crcIn[7] ^ data[0] ^ data[1] ^ data[5] ^
        data[6] ^ data[7];
crc[30] = crcIn[0] ^ crcIn[1] ^ crcIn[6] ^ crcIn[7] ^ data[0] ^ data[1] ^ data[6] ^ data[7];
crc[31] = crcIn[1] ^ crcIn[7] ^ data[1] ^ data[7];
end
endfunction
endclass : ethernet_sequence

`endif
