import pytest
from scapy.all import Ether, Raw
from src.ethernet_tester import EthernetConfig, EthernetLoopbackTester

@pytest.fixture
def config():
  return EthernetConfig(
    nic_iface = "enp8s0",
    pc_mac = "DE:AD:BE:EF:DE:AD",
    fpga_mac = "CA:FE:CA:FE:CA:FE",
    ether_type = 0x8000
  )

@pytest.mark.parametrize("payload_size",[48,64,128,256,1500])
def test_build_frame(config : EthernetConfig, payload_size : int):
  tester = EthernetLoopbackTester(config)
  frame = tester.build_frame(payload_size)
  assert isinstance(frame, Ether)
  assert frame.src == config.pc_mac
  assert frame.dst == config.fpga_mac
  assert frame.type == config.ether_type
  assert len(bytes(frame)) == payload_size + 14
