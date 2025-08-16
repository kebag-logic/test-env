"""
/**
 * @file ethernet_tester.py
 * @brief Ethernet loopback test software for FPGA MAC validation using Scapy.
 *
 * This script sends Ethernet frames with random payloads, receives them via loopback,
 * and verifies payload correctness.
 *
 * @author Oguz Kahraman
 * @version 1.0
 * @date 2025-08-08
 * @copyright Kebag Logic
 */
"""

from dataclasses import dataclass
from scapy.all import Ether, Raw, sendp, sniff, RandString
import time
import logging


"""
@brief: Ethernet test configuration container
"""


@dataclass
class EthernetConfig:
    # @brief: Network interface name (e.g., "enp4s0")
    nic_iface: str
    # @brief: Source MAC address for test packets
    pc_mac: str
    # @brief: Destination MAC address
    fpga_mac: str
    # @brief: Ethernet type
    ether_type: int = 0x8000


"""
@brief Result for each sent packet
"""


@dataclass
class PacketResult:
    """
    @brief: Result of sent packet True - received, False - lost
    """
    success: bool
    """
    @brief: Packet id to track evaluation of transmission
    """
    packet_id: int


"""
@brief: Ethernet loopback tester using Scapy
"""


class EthernetLoopbackTester:

    """
    @brief: Construct for initialize the tester with configuration
    @param: config EthernetConfig object containing interface, MACs, and EtherType.
    """
    def __init__(self, config: EthernetConfig):
        self.config = config
        self.packet_counter = 0  # packet_id assignment
        self.sent_packets = {}  # storing sent packet by packet_id

    """
    @brief: Create an Ethernet frame with a random payload
    @param: payload_size Size of the payload in bytes
    @return: Scapy Ether object containing the Ethernet frame
    """
    def build_frame(self, payload_size: int) -> Ether:
        random_payload = bytes(RandString(payload_size))
        return Ether(
            src=self.config.pc_mac,
            dst=self.config.fpga_mac,
            type=self.config.ether_type
        ) / Raw(load=random_payload)

    """
    @brief: Send a frame and check if it is echoed back, returning result with packet ID
    @param: payload_size Size of the payload in bytes
    @param: timeout Timeout in seconds to wait for response (default 2.0s)
    @return: PacketResult object with success flag and unique packet_id
    """
    def send_and_receive(self, payload_size: int, timeout: float = 2.0) -> PacketResult:
        self.packet_counter += 1
        pkt_id = self.packet_counter

        try:
            frame = self.build_frame(payload_size)
            self.sent_packets[pkt_id] = frame
            sendp(frame, self.config.nic_iface, verbose=False)

            packets = sniff(
              iface=self.config.nic_iface,
              timeout=timeout,
              count=1,
            )

            if len(packets) == 0:
                logging.error(f"[FAIL] No response for {pkt_id}")
                return PacketResult(success=False, packet_id=pkt_id)

            received_packet = packets[0]

            if bytes(received_packet) == bytes(frame):
                logging.info(f"[PASS] Payload size {payload_size} matched for packet_id = \
                             {pkt_id}!")
                return PacketResult(success=True, packet_id=pkt_id)
            else:
                logging.error(f"[FAIL] Packet received: {bytes(received_packet)} \
                        expected packet: {bytes(frame)} for packet_id = {pkt_id}!!")
                logging.error(f"[FAIL] Payload size {payload_size} mismatched \
                        received payload {len(bytes(received_packet))} for packet_id = {pkt_id}!!")

                return PacketResult(success=False, packet_id=pkt_id)
        except Exception as e:
            return PacketResult(False, pkt_id, f"Exception: {e}")


if __name__ == "__main__":
    cfg = EthernetConfig(
        nic_iface="enp8s0",
        pc_mac="DE:AD:BE:EF:DE:AD",
        fpga_mac="CA:FE:CA:FE:CA:FE",
        ether_type=0x8000
    )

    tester = EthernetLoopbackTester(cfg)
    plds = [64, 128, 256, 1500]

    for pld in plds:
        result = tester.send_and_receive(payload_size=pld)
        logging.info(f"Packet ID {result.packet_id} test result: \
                     {'PASS' if result.success else 'FAIL'}")
        time.sleep(1)
