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

endclass : ethernet_base_test

`endif 
