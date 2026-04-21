class wb_coverage extends ncsu_component#(.T(wb_transaction));
  `ncsu_register_object(wb_coverage)

  wb_configuration configuration;

  bit [1:0] address;
  bit       we;
  bit [7:0] data;

  covergroup wb_transaction_cg;
    option.per_instance = 1;
    option.name = get_full_name();

    WB_ADDRESS: coverpoint address {
      bins CSR  = {2'b00};
      bins DPR  = {2'b01};
      bins CMDR = {2'b10};
      bins FSMR = {2'b11};
    }

    WB_WE: coverpoint we {
      bins WRITE = {1'b1};
      bins READ  = {1'b0};
    }

    WB_DATA: coverpoint data {
      bins RANGE_0_63   = {[8'h00 : 8'h3F]};
      bins RANGE_64_127 = {[8'h40 : 8'h7F]};
      bins RANGE_128_255= {[8'h80 : 8'hFF]};
    }

    WB_addr_x_we: cross WB_ADDRESS, WB_WE;

  endgroup

  covergroup register_cg;
    option.per_instance = 1;
    option.name = get_full_name();

    WB_REGISTER: coverpoint address {
      bins CSR  = {2'b00};
      bins DPR  = {2'b01};
      bins CMDR = {2'b10};
      bins FSMR = {2'b11};
    }

  endgroup

  function new(string name = "", ncsu_component_base parent = null);
    super.new(name, parent);
    wb_transaction_cg = new;
    register_cg       = new;
  endfunction

  function void set_configuration(wb_configuration cfg);
    configuration = cfg;
  endfunction

  virtual function void nb_put(wb_transaction trans);
    address = trans.addr;
    we      = trans.we;
    data    = trans.data;
    wb_transaction_cg.sample();
    register_cg.sample();
  endfunction

endclass
