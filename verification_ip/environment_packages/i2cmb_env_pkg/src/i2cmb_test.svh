class i2cmb_test extends ncsu_component #(wb_transaction);
  `ncsu_register_object(i2cmb_test)

  i2cmb_env_configuration env_config;
  i2cmb_environment       env;

  function new(string name = "i2cmb_test", ncsu_component_base parent = null);
    super.new(name, parent);
  endfunction

  virtual function void build();
    super.build();
    env_config = new("i2cmb_env_configuration");
    env_config.get_interfaces();
    env = new("i2cmb_environment", this);
    env.set_configuration(env_config);
    env.build();
  endfunction

  virtual task run();
    env.run();
  endtask

endclass
