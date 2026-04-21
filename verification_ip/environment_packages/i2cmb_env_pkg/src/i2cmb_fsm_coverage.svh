// ================================================================
// i2cmb_fsm_coverage.svh
// Functional covergroups for mbit and mbyte FSM states + transitions
// Sampled in top.sv using DUT hierarchical signal references
// ================================================================

// ------------------------------------------------------------------
// mbit state encoding (from mbit.vhd to_std_logic_vector function)
// ------------------------------------------------------------------
// s_idle     = 4'h0    s_start_a  = 4'h1    s_start_b  = 4'h2
// s_start_c  = 4'h3    s_rw_a     = 4'h4    s_rw_b     = 4'h5
// s_rw_c     = 4'h6    s_rw_d     = 4'h7    s_rw_e     = 4'h8
// s_stop_a   = 4'h9    s_stop_b   = 4'hA    s_stop_c   = 4'hB
// s_rstart_a = 4'hC    s_rstart_b = 4'hD    s_rstart_c = 4'hE
// ------------------------------------------------------------------

covergroup mbit_state_cg (ref logic [3:0] mbit_st) @(posedge clk);
  option.per_instance = 1;
  option.name         = "mbit_state_cg";

  // All 15 mbit states
  MBIT_STATES: coverpoint mbit_st {
    bins IDLE      = {4'h0};
    bins START_A   = {4'h1};
    bins START_B   = {4'h2};
    bins START_C   = {4'h3};
    bins RW_A      = {4'h4};
    bins RW_B      = {4'h5};
    bins RW_C      = {4'h6};
    bins RW_D      = {4'h7};
    bins RW_E      = {4'h8};
    bins STOP_A    = {4'h9};
    bins STOP_B    = {4'hA};
    bins STOP_C    = {4'hB};
    bins RSTART_A  = {4'hC};
    bins RSTART_B  = {4'hD};
    bins RSTART_C  = {4'hE};
  }

  // All valid mbit state transitions
  MBIT_TRANSITIONS: coverpoint mbit_st {
    // START path: idle -> start_a -> start_b -> start_c
    bins idle_to_start_a       = (4'h0 => 4'h1);
    bins start_a_to_start_b    = (4'h1 => 4'h2);
    bins start_b_to_start_c    = (4'h2 => 4'h3);
    // From start_c: go to rw_a, stop_a (empty start+stop)
    bins start_c_to_rw_a       = (4'h3 => 4'h4);
    bins start_c_to_stop_a     = (4'h3 => 4'h9);
    // RW path: rw_a -> rw_b -> rw_c -> rw_d -> rw_e
    bins rw_a_to_rw_b          = (4'h4 => 4'h5);
    bins rw_b_to_rw_c          = (4'h5 => 4'h6);
    bins rw_c_to_rw_d          = (4'h6 => 4'h7);
    bins rw_d_to_rw_e          = (4'h7 => 4'h8);
    // From rw_e: next bit, stop, or repeated start
    bins rw_e_to_rw_a          = (4'h8 => 4'h4);
    bins rw_e_to_stop_a        = (4'h8 => 4'h9);
    bins rw_e_to_rstart_a      = (4'h8 => 4'hC);
    // STOP path: stop_a -> stop_b -> stop_c -> idle
    bins stop_a_to_stop_b      = (4'h9 => 4'hA);
    bins stop_b_to_stop_c      = (4'hA => 4'hB);
    bins stop_c_to_idle        = (4'hB => 4'h0);
    // REPEATED START path: rstart_a -> rstart_b -> rstart_c -> start_a
    bins rstart_a_to_rstart_b  = (4'hC => 4'hD);
    bins rstart_b_to_rstart_c  = (4'hD => 4'hE);
    bins rstart_c_to_start_a   = (4'hE => 4'h1);
    // ARB-LOST transitions (the missing 16.37%)
    bins rw_c_to_idle_arblost    = (4'h6 => 4'h0);
    bins rstart_c_to_idle_arblost= (4'hE => 4'h0);
  }
endgroup

// ------------------------------------------------------------------
// mbyte state encoding (from mbyte.vhd to_std_logic_vector function)
// ------------------------------------------------------------------
// s_idle          = 4'h0    s_bus_taken     = 4'h1
// s_start_pending = 4'h2    s_start         = 4'h3
// s_stop          = 4'h4    s_write         = 4'h5
// s_read          = 4'h6    s_wait          = 4'h7
// ------------------------------------------------------------------

covergroup mbyte_state_cg (ref logic [3:0] mbyte_st) @(posedge clk);
  option.per_instance = 1;
  option.name         = "mbyte_state_cg";

  // All 8 mbyte states
  MBYTE_STATES: coverpoint mbyte_st {
    bins IDLE          = {4'h0};
    bins BUS_TAKEN     = {4'h1};
    bins START_PENDING = {4'h2};
    bins START         = {4'h3};
    bins STOP          = {4'h4};
    bins WRITE         = {4'h5};
    bins READ          = {4'h6};
    bins WAIT          = {4'h7};
  }

  // All valid mbyte state transitions
  MBYTE_TRANSITIONS: coverpoint mbyte_st {
    // idle -> start_pending (START cmd while bus free)
    bins idle_to_start_pending   = (4'h0 => 4'h2);
    // idle -> wait (WAIT cmd)
    bins idle_to_wait            = (4'h0 => 4'h7);
    // idle stays idle (SET_BUS cmd)
    bins idle_to_idle            = (4'h0 => 4'h0);
    // start_pending -> start (bus becomes free)
    bins start_pending_to_start  = (4'h2 => 4'h3);
    // start -> bus_taken (START condition issued)
    bins start_to_bus_taken      = (4'h3 => 4'h1);
    // start -> idle (arb-lost during start)
    bins start_to_idle_arblost   = (4'h3 => 4'h0);
    // bus_taken -> start (repeated START cmd)
    bins bus_taken_to_start      = (4'h1 => 4'h3);
    // bus_taken -> stop
    bins bus_taken_to_stop       = (4'h1 => 4'h4);
    // bus_taken -> write
    bins bus_taken_to_write      = (4'h1 => 4'h5);
    // bus_taken -> read
    bins bus_taken_to_read       = (4'h1 => 4'h6);
    // bus_taken -> bus_taken (next cmd)
    bins bus_taken_to_bus_taken  = (4'h1 => 4'h1);
    // stop -> idle (STOP done)
    bins stop_to_idle            = (4'h4 => 4'h0);
    // write -> bus_taken (write done)
    bins write_to_bus_taken      = (4'h5 => 4'h1);
    // write -> idle (arb-lost)
    bins write_to_idle_arblost   = (4'h5 => 4'h0);
    // read -> bus_taken (read done)
    bins read_to_bus_taken       = (4'h6 => 4'h1);
    // read -> idle (arb-lost)
    bins read_to_idle_arblost    = (4'h6 => 4'h0);
    // wait -> idle (wait done)
    bins wait_to_idle            = (4'h7 => 4'h0);
  }
endgroup
