class wb_agent extends ncsu_component #(wb_transaction);
  `ncsu_register_object(wb_agent)

  wb_configuration configuration;
  wb_driver        driver;
  wb_monitor       monitor;
  wb_coverage      coverage;

  function new(string name = "wb_agent", ncsu_component_base parent = null);
    super.new(name, parent);
  endfunction

  function void set_configuration(wb_configuration cfg);
    configuration = cfg;
  endfunction

  virtual function void build();
    super.build();
    driver   = new("wb_driver",   this);
    monitor  = new("wb_monitor",  this);
    coverage = new("wb_coverage", this);
    driver.set_configuration(configuration);
    monitor.set_configuration(configuration);
    coverage.set_configuration(configuration);
    monitor.coverage = coverage;
  endfunction

  virtual task run();
    fork
      monitor.run();
    join_none
  endtask

endclass
