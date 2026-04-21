class i2cmb_coverage extends ncsu_component#(.T(wb_transaction));
  `ncsu_register_object(i2cmb_coverage)

  i2cmb_env_configuration configuration;

  bit [1:0] reg_addr;
  bit [2:0] data_cmdr;
  bit [7:0] data_dpr;

  covergroup i2cmb_coverage_cg;
    option.per_instance = 1;
    option.name = get_full_name();

    ADDR: coverpoint reg_addr {
      bins CSR  = {2'b00};
      bins DPR  = {2'b01};
      bins CMDR = {2'b10};
      bins FSMR = {2'b11};
    }

    CMDR: coverpoint data_cmdr {
      bins CMD_WRITE    = {3'b001};
      bins CMD_READ_ACK = {3'b010};
      bins CMD_READ_NAK = {3'b011};
      bins CMD_START    = {3'b100};
      bins CMD_STOP     = {3'b101};
      bins CMD_SET_BUS  = {3'b110};
    }

    DPR: coverpoint data_dpr {
      bins RANGE_0_31   = {[8'h00 : 8'h1F]};
      bins RANGE_32_63  = {[8'h20 : 8'h3F]};
      bins RANGE_64_127 = {[8'h40 : 8'h7F]};
      bins RANGE_128_255= {[8'h80 : 8'hFF]};
    }

  endgroup

  function new(string name = "", ncsu_component_base parent = null);
    super.new(name, parent);
    i2cmb_coverage_cg = new;
  endfunction

  function void set_configuration(i2cmb_env_configuration cfg);
    configuration = cfg;
  endfunction

  virtual function void nb_put(wb_transaction trans);
    reg_addr = trans.addr;
    if (trans.addr == 2'b10) data_cmdr = trans.data[2:0];
    if (trans.addr == 2'b01) data_dpr  = trans.data;
    i2cmb_coverage_cg.sample();
  endfunction

endclass
