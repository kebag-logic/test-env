`ifndef ETHERNET_TYPE_PKG_SV
`define ETHERNET_TYPE_PKG_SV

package ethernet_type_pkg;

  typedef enum logic [2:0] {
    NO_MALFORM,
    MALFORM_HEADER,
    MALFORM_DATA,
    MALFORM_CRC,
    _MALFORM_TYPE_COUNT
  } malform_type_t;

  parameter int MIN_PKT_LEN = 64;
  parameter int ETH_HEADER_START = 8;
  parameter int DST_MAC_LEN = 6;
  parameter int SRC_MAC_LEN = 6;
  parameter int ETH_TYPE_LEN = 2;
  parameter int HEADER_LEN = DST_MAC_LEN + SRC_MAC_LEN + ETH_TYPE_LEN;
  parameter int FCS_LEN = 4;
  parameter int MIN_ETH_PAYLOAD = MIN_PKT_LEN - (HEADER_LEN + FCS_LEN);
  parameter int MAX_ETH_PAYLOAD = 10000;

endpackage : ethernet_type_pkg


`endif // ETHERNET_TYPE_PKG_SV