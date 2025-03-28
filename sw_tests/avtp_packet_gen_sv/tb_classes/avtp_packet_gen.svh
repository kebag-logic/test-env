class avtp_packet_gen;

  avtp_common_hdr_t avtp_common_hdr;
  subtype_t subtype_random;
  avtp_control_subtype control_subtype;
  avtp_stream_subtype stream_subtype;
  avtp_alter_subtype alter_subtype;

  function new ();
    $display("[INFO][AVTP_PACKET_GEN] : AVTP Packet Gen Class is Generated");
  endfunction

  function avtp_common_hdr_t gen_random_subtype(ref logic [7:0] q[$]);
    subtype_random = subtype_t'($urandom_range(0,2));
    
    case (subtype_random)
      CONTROL_HDR : begin
        control_subtype = new();
        avtp_common_hdr = control_subtype.random_control();
        $display("[INFO][AVTP_PACKET_GEN] : avtp_common_hdr.name is %s ", avtp_common_hdr.name);
      end

      STREAM_HDR : begin
        stream_subtype = new();
        avtp_common_hdr = stream_subtype.random_stream();
        $display("[INFO][AVTP_PACKET_GEN] : avtp_common_hdr.name is %s ", avtp_common_hdr.name);
      end

      ALTER_HDR : begin
        alter_subtype = new();
        avtp_common_hdr = alter_subtype.random_alter();
        $display("[INFO][AVTP_PACKET_GEN] : avtp_common_hdr.name is %s ", avtp_common_hdr.name);
      end

      default : $display("Did not matched !");
    endcase 

    q.push_back(avtp_common_hdr.subtype);
    
    return avtp_common_hdr;

  endfunction

endclass