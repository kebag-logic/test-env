class avtp_adp_packet_gen extends avtp_control_subtype;

  adp_entity_capabilities_t adp_entity_capabilities;
  adp_talker_capabilities_t adp_talker_capabilities;
  adp_listener_capabilities_t adp_listener_capabilities;
  adp_controller_capabilities_t adp_controller_capabilities; // for now zero

  logic [7:0] tmp[$];
  avtp_adp_t avtp_adp;

  function new();
    super.new();
    $display("[INFO][AVTP_ADP_PACKET_GEN] : The ADP Packet is being Generated");
  endfunction

  function subtype_t subtype_gen();
    super.subtype_gen();
  endfunction

  function avtp_common_hdr_t subtype_header_gen();
    // Assign ADP to the packet subtype and name
    subtype_cntrl = ADP;
    avtp_common_hdr.subtype = subtype_cntrl;
    avtp_common_hdr.name = subtype_cntrl.name();
    count++;
    return avtp_common_hdr;
  endfunction

  function void avtp_packet_gen(ref logic [7:0] q[$]);
    super.avtp_packet_gen(q);
    avtp_common_hdr.h = 0;
    avtp_common_hdr.ver = 0;
    avtp_adp.avtp_common_hdr = avtp_common_hdr;
    avtp_adp.adp_message_type = ENTITY_DISCOVER;
    // avtp_adp.valid_time = $urandom_range(0,31);
    avtp_adp.valid_time = 5'h8;
    avtp_adp.control_data_length = 11'h56;
    avtp_adp.entity_id = 64'hFFFF_EEEE_CCCC_DDDD;
    avtp_adp.entity_model_id = 64'hF0F0_F0F0_F0F0_F0F0;
    // The rest of the fields are randomized for now.
    q.push_back({avtp_common_hdr.h, avtp_common_hdr.ver, avtp_adp.adp_message_type});
    tmp = {>>8{avtp_adp.valid_time,avtp_adp.control_data_length}};

    foreach (tmp[i]) begin
      q.push_back(tmp[i]);
    end

    tmp = {>>8{avtp_adp.entity_id, avtp_adp.entity_model_id}};
    foreach (tmp[i]) 
      q.push_back(tmp[i]);
    

  endfunction


endclass