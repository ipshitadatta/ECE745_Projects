class i2c_monitor extends ncsu_component #(i2c_transaction);
  `ncsu_register_object(i2c_monitor)
  i2c_configuration                  configuration;
  ncsu_component #(i2c_transaction)  scoreboard;
  ncsu_component #(i2c_transaction)  coverage;
  function new(string name = "i2c_monitor", ncsu_component_base parent = null);
    super.new(name, parent);
  endfunction
  function void set_configuration(i2c_configuration cfg);
    configuration = cfg;
  endfunction
  virtual task run();
    i2c_transaction trans;
    bit [6:0]       addr;
    i2c_op_t        op;
    bit [7:0]       data[];
    forever begin
      configuration.i2c_bus.monitor(addr, op, data);
      trans      = new("i2c_monitored");
      trans.op   = op;
      trans.addr = addr;
      trans.data = new[data.size()];
      foreach (data[i]) trans.data[i] = data[i];
      if (scoreboard != null) scoreboard.nb_put(trans);
      if (coverage   != null) coverage.nb_put(trans);
    end
  endtask
endclass
