from dataclasses import dataclass
from scapy.all import Ether, sendp, sniff, RandString
import time
import logging

@dataclass
class EthernetConfig:
  nic_iface: str
  pc_mac : str
  fpga_mac : str
  ether_type : int = 0x8000


class EthernetLoopbackTester:

  def __init__(self,config: EthernetConfig):
    self.config = config

  def build_frame(self, payload_size: int) -> Ether:
    return Ether(
      src = self.config.pc_mac,
      dst = self.config.fpga_mac,
      type = self.config.ether_type
    ) / RandString(payload_size)
  
  def send_and_receive(self, payload_size: int, timeout : float = 2.0) -> bool:
    frame = self.build_frame(payload_size)
    sendp(frame, self.config.nic_iface, verbose=False)



if __name__ == "__main__":
  cfg = EthernetConfig(
    nic_iface = "enp4s0",
    pc_mac = "DE:AD:BE:EF:DE:AD",
    fpga_mac = "CA:FE:CA:FE:CA",
    ether_type = 0x8000
  )