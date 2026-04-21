class i2cmb_predictor extends ncsu_component #(wb_transaction);
  `ncsu_register_object(i2cmb_predictor)

  i2cmb_scoreboard scoreboard;

  localparam bit [1:0] ADDR_DPR      = 2'h1;
  localparam bit [1:0] ADDR_CMDR     = 2'h2;
  localparam bit [7:0] CMD_WRITE     = 8'h01;
  localparam bit [7:0] CMD_READ_ACK  = 8'h02;
  localparam bit [7:0] CMD_READ_NAK  = 8'h03;
  localparam bit [7:0] CMD_START     = 8'h04;
  localparam bit [7:0] CMD_STOP      = 8'h05;

  typedef enum {
    PRED_IDLE, PRED_STARTED, PRED_ADDR_SEEN,
    PRED_WRITE_DATA_DPR, PRED_WRITE_DATA_CMD,
    PRED_READ_CMD, PRED_READ_DATA_WAIT, PRED_READ_STOP
  } pred_state_e;

  pred_state_e  state = PRED_IDLE;
  bit [6:0]     xfer_addr;
  i2c_op_t      xfer_op;
  bit [7:0]     xfer_data[];
  int           data_count;

  function new(string name = "i2cmb_predictor", ncsu_component_base parent = null);
    super.new(name, parent);
    xfer_data = new[0];
  endfunction

  virtual function void nb_put(input wb_transaction trans);
    case (state)
      PRED_IDLE: begin
        if (trans.we && trans.addr == ADDR_CMDR && trans.data == CMD_START) begin
          xfer_data  = new[0];
          data_count = 0;
          state      = PRED_STARTED;
        end
      end
      PRED_STARTED: begin
        if (trans.we && trans.addr == ADDR_DPR) begin
          xfer_addr = trans.data[7:1];
          xfer_op   = i2c_op_t'(trans.data[0]);
          state     = PRED_ADDR_SEEN;
        end
      end
      PRED_ADDR_SEEN: begin
        if (trans.we && trans.addr == ADDR_CMDR && trans.data == CMD_WRITE) begin
          if (xfer_op == WRITE) state = PRED_WRITE_DATA_DPR;
          else                  state = PRED_READ_CMD;
        end
      end
      PRED_WRITE_DATA_DPR: begin
        if (trans.we && trans.addr == ADDR_DPR) begin
          xfer_data = new[data_count+1](xfer_data);
          xfer_data[data_count] = trans.data;
          data_count++;
          state = PRED_WRITE_DATA_CMD;
        end
        else if (trans.we && trans.addr == ADDR_CMDR && trans.data == CMD_STOP) begin
          emit_transfer();
          state = PRED_IDLE;
        end
      end
      PRED_WRITE_DATA_CMD: begin
        if (trans.we && trans.addr == ADDR_CMDR) begin
          if      (trans.data == CMD_WRITE) state = PRED_WRITE_DATA_DPR;
          else if (trans.data == CMD_STOP)  begin emit_transfer(); state = PRED_IDLE; end
        end
      end
      PRED_READ_CMD: begin
        // Handle both READ_ACK (more bytes) and READ_NAK (last byte)
        if (trans.we && trans.addr == ADDR_CMDR &&
            (trans.data == CMD_READ_NAK || trans.data == CMD_READ_ACK))
          state = PRED_READ_DATA_WAIT;
      end
      PRED_READ_DATA_WAIT: begin
        if (!trans.we && trans.addr == ADDR_DPR) begin
          xfer_data = new[data_count+1](xfer_data);
          xfer_data[data_count] = trans.data;
          data_count++;
          state = PRED_READ_CMD;  // go back - might be more reads
        end
      end
      PRED_READ_STOP: begin
        if (trans.we && trans.addr == ADDR_CMDR && trans.data == CMD_STOP) begin
          emit_transfer();
          state = PRED_IDLE;
        end
      end
      default: state = PRED_IDLE;
    endcase

    // Detect STOP from READ_CMD state (after last NAK data was read)
    if (state == PRED_READ_CMD &&
        trans.we && trans.addr == ADDR_CMDR && trans.data == CMD_STOP) begin
      emit_transfer();
      state = PRED_IDLE;
    end
  endfunction

  local function void emit_transfer();
    i2c_transaction predicted;
    predicted      = new("predicted_i2c");
    predicted.op   = xfer_op;
    predicted.addr = xfer_addr;
    predicted.data = new[xfer_data.size()](xfer_data);
    if (scoreboard != null) scoreboard.add_predicted(predicted);
  endfunction

endclass
