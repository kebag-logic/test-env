"""
/**
 * @file ethernet_tester_test.py
 * @brief Unit tests for Ethernet loopback tester using pytest and mocking.
 *
 * This test suite validates the EthernetLoopbackTester functionality including
 * frame building, successful loopback scenarios, and failure conditions.
 *
 * @author Oguz Kahraman
 * @version 1.0
 * @date 2025-08-09
 * @copyright Kebag Logic
 */
"""
import pytest
from scapy.all import Ether
from src.ethernet_tester import EthernetConfig, EthernetLoopbackTester, PacketResult
from unittest.mock import patch

"""
@brief: Fixture providing standard Ethernet configuration for tests
@return: EthernetConfig object with test parameters
"""


@pytest.fixture
def config():
    return EthernetConfig(
        nic_iface="enp8s0",
        pc_mac="DE:AD:BE:EF:DE:AD",
        fpga_mac="CA:FE:CA:FE:CA:FE",
        ether_type=0x8000
    )


"""
@brief: Test Ethernet frame building with various payload sizes
@param: config EthernetConfig fixture providing test configuration
@param: payload_size Size of the payload in bytes (parametrized)
"""


@pytest.mark.parametrize("payload_size", [48, 64, 128, 256, 1500])
def test_build_frame(config: EthernetConfig, payload_size: int):
    tester = EthernetLoopbackTester(config)
    frame = tester.build_frame(payload_size)
    assert isinstance(frame, Ether)
    assert frame.src == config.pc_mac
    assert frame.dst == config.fpga_mac
    assert frame.type == config.ether_type
    assert len(bytes(frame)) == payload_size + 14


"""
@brief: Test send and receive failure scenario (no response/timeout)
@param: config EthernetConfig fixture providing test configuration
@param: payload_size Size of the payload in bytes (parametrized)
"""


@pytest.mark.parametrize("payload_size", [48, 64, 128, 256, 1500])
def test_send_and_receive_failure(config: EthernetConfig, payload_size: int):
    tester = EthernetLoopbackTester(config)

    with patch("src.ethernet_tester.sendp") as mock_sendp, \
         patch("src.ethernet_tester.sniff") as mock_sniff:

        result = tester.send_and_receive(payload_size)

        mock_sendp.assert_called_once()
        mock_sniff.assert_called_once()

        assert isinstance(result, PacketResult)
        assert result.success is False


"""
@brief: Test send and receive pass scenario with loopback simulation
@param: config EthernetConfig fixture providing test configuration
@param: payload_size Size of the payload in bytes (parametrized)
"""


@pytest.mark.parametrize("payload_size", [48, 64, 128, 256, 1500])
def test_send_and_receive_pass(config: EthernetConfig, payload_size: int):
    tester = EthernetLoopbackTester(config)

    """
    @brief: Mock function to simulate loopback behavior
    @return: List containing the sent packet
    """
    def mock_sniff_loopback(*args, **kwargs):
        return [tester.sent_packets[tester.packet_counter]]

    with patch("src.ethernet_tester.sendp") as mock_sendp, \
         patch("src.ethernet_tester.sniff", side_effect=mock_sniff_loopback) as mock_sniff:

        result = tester.send_and_receive(payload_size)

        mock_sendp.assert_called_once()
        mock_sniff.assert_called_once()

        assert isinstance(result, PacketResult)
        assert result.success is True
