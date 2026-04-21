class i2c_agent extends ncsu_component #(i2c_transaction);
  `ncsu_register_object(i2c_agent)

  i2c_configuration configuration;
  i2c_driver        driver;
  i2c_monitor       monitor;
  i2c_coverage      coverage;

  function new(string name = "i2c_agent", ncsu_component_base parent = null);
    super.new(name, parent);
  endfunction

  function void set_configuration(i2c_configuration cfg);
    configuration = cfg;
  endfunction

  virtual function void build();
    super.build();
    driver   = new("i2c_driver",   this);
    monitor  = new("i2c_monitor",  this);
    coverage = new("i2c_coverage", this);
    driver.set_configuration(configuration);
    monitor.set_configuration(configuration);
    coverage.set_configuration(configuration);
    monitor.scoreboard = coverage;
  endfunction

  virtual task run();
    fork
      driver.run();
      monitor.run();
    join_none
  endtask

endclass
