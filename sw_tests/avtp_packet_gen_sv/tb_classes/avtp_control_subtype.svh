class avtp_control_subtype;

  avtp_common_hdr_t avtp_common_hdr;
  static int count = 0;

  function new();
    $display("[INFO][AVTP_CONTROL_SUBTYPE] : The Control Packet is being Generated");
    count++;
  endfunction

  virtual function avtp_common_hdr_t random_control();
    subtype_control_t  subtype_cntrl;
    subtype_cntrl = subtype_control_t'($urandom_range(subtype_cntrl.first(), subtype_cntrl.last()));
    $display("[INFO][AVTP_CONTROL_SUBTYPE] : The Subtype of the Control header is %s", subtype_cntrl.name());
    avtp_common_hdr.subtype = subtype_cntrl;
    avtp_common_hdr.name = subtype_cntrl.name();
    return avtp_common_hdr;
  endfunction

endclass