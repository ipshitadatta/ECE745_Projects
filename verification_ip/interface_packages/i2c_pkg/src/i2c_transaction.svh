class i2c_transaction extends ncsu_transaction;
  `ncsu_register_object(i2c_transaction)

  i2c_op_t  op;
  bit [6:0] addr;
  bit [7:0] data[];

  function new(string name = "i2c_transaction");
    super.new(name);
    data = new[0];
  endfunction

  virtual function string convert2string();
    string s;
    s = $sformatf("%s op=%s addr=0x%02h data=",
                  super.convert2string(), op.name(), addr);
    foreach (data[i]) s = {s, $sformatf("0x%02h ", data[i])};
    return s;
  endfunction

endclass
