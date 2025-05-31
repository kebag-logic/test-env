`ifndef ETHERNET_MIX_FRAME_TEST_SV
`define ETHERNET_MIX_FRAME_TEST_SV
class ethernet_mix_frame_test extends ethernet_base_test;
  `uvm_component_utils(ethernet_mix_frame_test);

  ethernet_sequence seq;
  reset_sequence reset_seq;
  virtual mac_ctrl_if mac_ctrl_vif;
  int packet_number;
  int cfg_ifg_val;

  function new(string name = "ethernet_mix_frame_test", uvm_component parent = null);
    super.new(name,parent);
  endfunction : new

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    // Create the sequence
    seq = ethernet_sequence::type_id::create("seq");
    if(seq == null)
      `uvm_fatal("TEST", "there is no seq..");
    reset_seq = reset_sequence::type_id::create("reset_seq");
    if(reset_seq == null)
      `uvm_fatal("TEST", "there is no reset_seq..");
    if(!uvm_config_db #(virtual mac_ctrl_if)::get(this, "","mac_ctrl_vif", mac_ctrl_vif))
      `uvm_fatal("TEST",{"Error to get virtual interface :",get_full_name(),".vif"});
  endfunction : build_phase

  task run_phase(uvm_phase phase);
    phase.raise_objection(this);
    reset_seq.start(null);
    packet_number = $urandom_range(1,100);
    for (int i =0; i< packet_number; i++)begin
      seq.num_pkt = 1;
      env.tx_scoreboard.expected_pkt_count = seq.num_pkt;
      env.mac_status_mon.expected_rx_count = seq.num_pkt;
      seq.is_jumbo = $urandom_range(0,1);
      `uvm_info("RUN_PHASE", $sformatf("IS JUMBO? %0d .",seq.is_jumbo), UVM_LOW)
      seq.is_malformed = $urandom_range(0,1);
      `uvm_info("RUN_PHASE", $sformatf("IS MALFORMED? %0d .",seq.is_malformed), UVM_LOW)
      cfg_ifg_val = $urandom_range(12,100);
      mac_ctrl_vif.cfg_ifg = cfg_ifg_val;
      `uvm_info("RUN_PHASE", $sformatf("CFG_IFG VAL %0d.",cfg_ifg_val), UVM_LOW)
      `uvm_info("RUN_PHASE", $sformatf("Starting sequence with %0d packets.",i), UVM_LOW)
      seq.start(env.eth_tx_agent.tx_sequencer);
      seq.start(env.eth_rx_agent.rx_sequencer);

      env.tx_scoreboard.pkt_received_event.wait_on();
      env.mac_status_mon.rx_done_event.wait_on();

      env.tx_scoreboard.pkt_received_event.reset();
      env.mac_status_mon.rx_done_event.reset();
    end
    phase.drop_objection(this);
  endtask : run_phase

endclass : ethernet_mix_frame_test

`endif // ETHERNET_MIX_FRAME_TEST_SV

