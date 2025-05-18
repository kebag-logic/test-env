`ifndef ETHERNET_CRC_FAIL_TEST_SV
`define ETHERNET_CRC_FAIL_TEST_SV
class ethernet_crc_fail_test extends ethernet_base_test;
  `uvm_component_utils(ethernet_crc_fail_test);

  ethernet_sequence seq;
  reset_sequence reset_seq;

  function new(string name = "ethernet_crc_fail_test", uvm_component parent = null);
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
  endfunction : build_phase

  task run_phase(uvm_phase phase);
    phase.raise_objection(this);

    reset_seq.start(null);
    seq.num_pkt = 20;
    seq.is_malformed = 1;
    env.mac_status_mon.expected_rx_count = seq.num_pkt;
    `uvm_info("RUN_PHASE", $sformatf("Starting sequence with %0d packets.",seq.num_pkt), UVM_LOW)
    seq.start(env.eth_rx_agent.rx_sequencer);
    fork
      begin
        env.mac_status_mon.rx_done_event.wait_on();
      end
      begin
        #50us;
        `uvm_error("TIMEOUT", "Test timeout: not all packets were processed.");
      end
    join_any
    phase.drop_objection(this);
  endtask : run_phase

endclass : ethernet_crc_fail_test

`endif // ETHERNET_CRC_FAIL_TEST_SV

