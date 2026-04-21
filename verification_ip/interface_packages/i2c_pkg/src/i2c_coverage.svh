class i2c_coverage extends ncsu_component#(.T(i2c_transaction));
  `ncsu_register_object(i2c_coverage)

  i2c_configuration configuration;

  i2c_op_t op;
  bit [6:0] address;
  bit [7:0] data_val;

  covergroup i2c_transaction_cg;
    option.per_instance = 1;
    option.name = get_full_name();

    I2C_OP: coverpoint op {
      bins WRITE = {WRITE};
      bins READ  = {READ};
    }

    I2C_ADDRESS: coverpoint address {
      bins LOW_ADDR  = {[7'h00 : 7'h3F]};
      bins HIGH_ADDR = {[7'h40 : 7'h7F]};
    }

    I2C_DATA: coverpoint data_val {
      bins RANGE_0_31   = {[8'h00 : 8'h1F]};
      bins RANGE_32_63  = {[8'h20 : 8'h3F]};
      bins RANGE_64_127 = {[8'h40 : 8'h7F]};
      bins RANGE_128_255= {[8'h80 : 8'hFF]};
    }

    I2C_addr_x_op: cross I2C_ADDRESS, I2C_OP;

  endgroup

  function new(string name = "", ncsu_component_base parent = null);
    super.new(name, parent);
    i2c_transaction_cg = new;
  endfunction

  function void set_configuration(i2c_configuration cfg);
    configuration = cfg;
  endfunction

  virtual function void nb_put(i2c_transaction trans);
    op       = trans.op;
    address  = trans.addr;
    data_val = (trans.data.size() > 0) ? trans.data[0] : 8'h00;
    i2c_transaction_cg.sample();
  endfunction

endclass
