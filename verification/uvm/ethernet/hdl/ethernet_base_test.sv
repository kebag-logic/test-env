/**
 * @file ethernet_base_test.sv
 * @brief Virtual UVM test class for instantiating the Ethernet environment.
 *
 * This is a base virtual test from which all other Ethernet tests inherit.
 * It instantiates the `ethernet_env` and sets up the basic test structure.
 *
 * @author Oguz Kahraman
 * @version 1.0
 * @date 2025-05-29
 * @copyright Kebag Logic
 */

`include "ethernet_env.sv"

`ifndef ETHERNET_BASE_TEST_SV
`define ETHERNET_BASE_TEST_SV

/**
 * @class ethernet_base_test
 * @extends uvm_test
 * @brief Base class for all Ethernet UVM tests.
 *
 * This virtual test instantiates the Ethernet UVM environment.
 * All concrete test scenarios should extend from this base class.
 */
class ethernet_base_test extends uvm_test;

  /// UVM factory registration macro
  `uvm_component_utils(ethernet_base_test);

  /// Handle to the Ethernet environment
  ethernet_env env;
  /// Time the run phase stays alive after the test drops its objection
  time drain_time = 20us;

  /**
   * @brief Constructor
   * @param name Component instance name
   * @param parent Parent UVM component
   */
  function new(string name = "ethernet_base_test", uvm_component parent=null);
    super.new(name,parent);
  endfunction : new

  /**
   * @brief Build phase - creates and configures the Ethernet environment.
   * @param phase Current UVM phase
   */
  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    // Create the env
    env = ethernet_env::type_id::create("env",this);
    if(env == null)begin
      `uvm_fatal("TEST", "Environment or sequencer is null!");
    end
  endfunction : build_phase

  /**
   * @brief Connect phase - used to connect components, currently empty.
   * @param phase Current UVM phase
   */
  virtual function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
  endfunction : connect_phase

  /**
   * @brief Sets the run phase drain time so in-flight packets reach the scoreboards.
   *
   * Tests end on MAC status pulses, which fire before the last frame leaves the DUT. The
   * drain time keeps the run phase alive after the final objection drop, so that
   * check_phase only reports packets that were really lost.
   * @param phase Current UVM phase
   */
  virtual function void start_of_simulation_phase(uvm_phase phase);
    uvm_phase run_ph;
    super.start_of_simulation_phase(phase);
    run_ph = phase.find_by_name("run", 0);
    if (run_ph == null)
      `uvm_fatal("TEST", "Cannot find run phase to set drain time")
    run_ph.get_objection().set_drain_time(this, drain_time);
  endfunction : start_of_simulation_phase

  /**
   * @brief Waits until both scoreboards have compared every queued packet.
   *
   * MAC status pulses fire before the last RX frame leaves the DUT. Call this before resetting
   * the DUT mid-test, otherwise the in-flight frame is flushed and every following frame is
   * compared against a stale expected packet.
   * @param timeout Maximum time to wait before reporting an error
   */
  task wait_scoreboards_idle(time timeout = 200us);
    time waited = 0;
    while (!(env.tx_scoreboard.is_idle() && env.rx_scoreboard.is_idle())) begin
      if (waited >= timeout) begin
        `uvm_error("TEST", "Scoreboards still waiting for packets before DUT reset")
        return;
      end
      #1us;
      waited += 1us;
    end
  endtask : wait_scoreboards_idle

endclass : ethernet_base_test

`endif 
