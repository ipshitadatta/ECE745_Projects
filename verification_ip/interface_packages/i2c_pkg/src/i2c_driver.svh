class i2c_driver extends ncsu_component #(i2c_transaction);
  `ncsu_register_object(i2c_driver)

  i2c_configuration configuration;
  mailbox #(i2c_transaction) read_data_mbx;

  function new(string name = "i2c_driver", ncsu_component_base parent = null);
    super.new(name, parent);
    read_data_mbx = new();
  endfunction

  function void set_configuration(i2c_configuration cfg);
    configuration = cfg;
  endfunction

  virtual task bl_put(input i2c_transaction trans);
    if (trans.op == READ)
      read_data_mbx.put(trans);
  endtask

  virtual task run();
    i2c_op_t        op;
    bit [7:0]       write_data[];
    bit [7:0]       read_data[];
    bit             xfer_done;
    i2c_transaction read_trans;

    forever begin
      configuration.i2c_bus.wait_for_i2c_transfer(op, write_data);
      if (op == READ) begin
        read_data_mbx.get(read_trans);
        read_data = new[read_trans.data.size()];
        foreach (read_trans.data[i]) read_data[i] = read_trans.data[i];
        configuration.i2c_bus.provide_read_data(read_data, xfer_done);
      end
    end
  endtask

endclass
