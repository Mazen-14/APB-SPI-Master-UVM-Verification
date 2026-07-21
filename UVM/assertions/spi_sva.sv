`ifndef SPI_SVA_SV
`define SPI_SVA_SV
`timescale 1ns/1ps

`define SPI_ASSERT_FAIL(NAME) begin $display("[ASSERTION_ERROR] %s failed", NAME); $error("[ASSERTION_ERROR] %s failed", NAME); uvm_pkg::uvm_report_error("ASSERTION_ERROR", {NAME, " failed"}, uvm_pkg::UVM_NONE); end

module spi_regfile_sva(
    input wire PCLK,
    input wire PRESETn,
    input wire PSEL,
    input wire PENABLE,
    input wire PWRITE,
    input wire [7:0] PADDR,
    input wire [31:0] PWDATA,
    input wire [31:0] PRDATA,
    input wire PREADY,
    input wire PSLVERR,
    input wire ctrl_en,
    input wire ctrl_mstr,
    input wire [1:0] ctrl_mode,
    input wire ctrl_lsb_first,
    input wire ctrl_loopback,
    input wire [1:0] ctrl_width,
    input wire [15:0] clk_div,
    input wire [3:0] ss_en,
    input wire [3:0] ss_val,
    input wire [4:0] int_stat,
    input wire [4:0] int_en,
    input wire [7:0] delay_cfg,
    input wire IRQ,
    input wire [3:0] SS_n,
    input wire [31:0] tx_push_data,
    input wire tx_push_valid,
    input wire tx_push_accepted,
    input wire tx_push_dropped,
    input wire tx_full_w,
    input wire tx_empty_w,
    input wire [3:0] tx_count,
    input wire tx_pop,
    input wire [31:0] rx_push_data,
    input wire rx_push_valid,
    input wire rx_full_w,
    input wire rx_empty_w,
    input wire [3:0] rx_count,
    input wire rx_pop_this_cycle,
    input wire busy_in,
    input wire transfer_done_pulse
);
    localparam bit [7:0] OFF_CTRL = 8'h00;
    localparam bit [7:0] OFF_STATUS = 8'h04;
    localparam bit [7:0] OFF_TX_DATA = 8'h08;
    localparam bit [7:0] OFF_RX_DATA = 8'h0c;
    localparam bit [7:0] OFF_CLK_DIV = 8'h10;
    localparam bit [7:0] OFF_SS_CTRL = 8'h14;
    localparam bit [7:0] OFF_INT_EN = 8'h18;
    localparam bit [7:0] OFF_INT_STAT = 8'h1c;
    localparam bit [7:0] OFF_DELAY = 8'h20;
    wire apb_access = PSEL && PENABLE;
    wire apb_write = apb_access && PWRITE;
    wire apb_read = apb_access && !PWRITE;
    wire [4:0] event_mask = {
        transfer_done_pulse,
        rx_push_valid && rx_full_w,
        tx_push_dropped,
        rx_push_valid && !rx_full_w && rx_count == 4'd7,
        tx_pop && tx_count == 4'd1
    };

    a_reset_regs: assert property(@(posedge PCLK) !PRESETn |-> (!ctrl_en && !ctrl_mstr && ctrl_mode == 0 && !ctrl_lsb_first && !ctrl_loopback && ctrl_width == 0 && clk_div == 0 && ss_en == 0 && ss_val == 0 && int_stat == 0 && int_en == 0 && delay_cfg == 0 && tx_count == 0 && rx_count == 0))
    else `SPI_ASSERT_FAIL("a_reset_regs")
    a_penable_psel: assert property(@(posedge PCLK) disable iff(!PRESETn) PENABLE |-> PSEL)
    else `SPI_ASSERT_FAIL("a_penable_psel")
    a_setup_access_stable: assert property(@(posedge PCLK) disable iff(!PRESETn) (PSEL && !PENABLE) |=> (PSEL && PENABLE && PADDR == $past(PADDR) && PWRITE == $past(PWRITE) && (!PWRITE || PWDATA == $past(PWDATA))))
    else `SPI_ASSERT_FAIL("a_setup_access_stable")
    a_zero_wait: assert property(@(posedge PCLK) disable iff(!PRESETn) apb_access |-> (PREADY && !PSLVERR))
    else `SPI_ASSERT_FAIL("a_zero_wait")
    a_ctrl_write: assert property(@(posedge PCLK) disable iff(!PRESETn) (apb_write && PADDR == OFF_CTRL) |=> ({ctrl_width, ctrl_loopback, ctrl_lsb_first, ctrl_mode, ctrl_mstr, ctrl_en} == $past(PWDATA[7:0])))
    else `SPI_ASSERT_FAIL("a_ctrl_write")
    a_clk_div_write: assert property(@(posedge PCLK) disable iff(!PRESETn) (apb_write && PADDR == OFF_CLK_DIV) |=> clk_div == $past(PWDATA[15:0]))
    else `SPI_ASSERT_FAIL("a_clk_div_write")
    a_ss_write: assert property(@(posedge PCLK) disable iff(!PRESETn) (apb_write && PADDR == OFF_SS_CTRL) |=> ({ss_val, ss_en} == $past(PWDATA[7:0])))
    else `SPI_ASSERT_FAIL("a_ss_write")
    a_int_en_write: assert property(@(posedge PCLK) disable iff(!PRESETn) (apb_write && PADDR == OFF_INT_EN) |=> int_en == $past(PWDATA[4:0]))
    else `SPI_ASSERT_FAIL("a_int_en_write")
    a_delay_write: assert property(@(posedge PCLK) disable iff(!PRESETn) (apb_write && PADDR == OFF_DELAY) |=> delay_cfg == $past(PWDATA[7:0]))
    else `SPI_ASSERT_FAIL("a_delay_write")
    a_status_readback: assert property(@(posedge PCLK) disable iff(!PRESETn) (apb_read && PADDR == OFF_STATUS) |-> (PRDATA == {25'b0, int_stat[3], int_stat[2], rx_empty_w, rx_full_w, tx_empty_w, tx_full_w, busy_in}))
    else `SPI_ASSERT_FAIL("a_status_readback")
    a_ctrl_readback: assert property(@(posedge PCLK) disable iff(!PRESETn) (apb_read && PADDR == OFF_CTRL) |-> (PRDATA == {24'b0, ctrl_width, ctrl_loopback, ctrl_lsb_first, ctrl_mode, ctrl_mstr, ctrl_en}))
    else `SPI_ASSERT_FAIL("a_ctrl_readback")
    a_clk_div_readback: assert property(@(posedge PCLK) disable iff(!PRESETn) (apb_read && PADDR == OFF_CLK_DIV) |-> (PRDATA == {16'b0, clk_div}))
    else `SPI_ASSERT_FAIL("a_clk_div_readback")
    a_ss_readback: assert property(@(posedge PCLK) disable iff(!PRESETn) (apb_read && PADDR == OFF_SS_CTRL) |-> (PRDATA == {24'b0, ss_val, ss_en}))
    else `SPI_ASSERT_FAIL("a_ss_readback")
    a_int_readback: assert property(@(posedge PCLK) disable iff(!PRESETn) (apb_read && PADDR == OFF_INT_EN) |-> (PRDATA == {27'b0, int_en}))
    else `SPI_ASSERT_FAIL("a_int_readback")
    a_int_stat_readback: assert property(@(posedge PCLK) disable iff(!PRESETn) (apb_read && PADDR == OFF_INT_STAT) |-> (PRDATA == {27'b0, int_stat}))
    else `SPI_ASSERT_FAIL("a_int_stat_readback")
    a_delay_readback: assert property(@(posedge PCLK) disable iff(!PRESETn) (apb_read && PADDR == OFF_DELAY) |-> (PRDATA == {24'b0, delay_cfg}))
    else `SPI_ASSERT_FAIL("a_delay_readback")
    a_tx_read_zero: assert property(@(posedge PCLK) disable iff(!PRESETn) (apb_read && PADDR == OFF_TX_DATA) |-> PRDATA == 0)
    else `SPI_ASSERT_FAIL("a_tx_read_zero")
    a_rx_empty_read_zero: assert property(@(posedge PCLK) disable iff(!PRESETn) (apb_read && PADDR == OFF_RX_DATA && rx_empty_w) |-> (PRDATA == 0 && !rx_pop_this_cycle))
    else `SPI_ASSERT_FAIL("a_rx_empty_read_zero")
    a_reserved_read_zero: assert property(@(posedge PCLK) disable iff(!PRESETn) (apb_read && PADDR >= 8'h24) |-> PRDATA == 0)
    else `SPI_ASSERT_FAIL("a_reserved_read_zero")
    a_tx_disabled_no_push: assert property(@(posedge PCLK) disable iff(!PRESETn) (apb_write && PADDR == OFF_TX_DATA && !ctrl_en) |-> !tx_push_valid)
    else `SPI_ASSERT_FAIL("a_tx_disabled_no_push")
    a_tx_mask_w8: assert property(@(posedge PCLK) disable iff(!PRESETn) (tx_push_valid && ctrl_width == 2'b00) |-> tx_push_data == {24'b0, PWDATA[7:0]})
    else `SPI_ASSERT_FAIL("a_tx_mask_w8")
    a_tx_mask_w16: assert property(@(posedge PCLK) disable iff(!PRESETn) (tx_push_valid && ctrl_width == 2'b01) |-> tx_push_data == {16'b0, PWDATA[15:0]})
    else `SPI_ASSERT_FAIL("a_tx_mask_w16")
    a_tx_mask_w32: assert property(@(posedge PCLK) disable iff(!PRESETn) (tx_push_valid && ctrl_width inside {2'b10, 2'b11}) |-> tx_push_data == PWDATA)
    else `SPI_ASSERT_FAIL("a_tx_mask_w32")
    a_tx_accept_count_inc: assert property(@(posedge PCLK) disable iff(!PRESETn) (tx_push_accepted && !tx_pop) |=> tx_count == $past(tx_count) + 1)
    else `SPI_ASSERT_FAIL("a_tx_accept_count_inc")
    a_tx_pop_count_dec: assert property(@(posedge PCLK) disable iff(!PRESETn) (tx_pop && !tx_push_accepted && tx_count != 0) |=> tx_count == $past(tx_count) - 1)
    else `SPI_ASSERT_FAIL("a_tx_pop_count_dec")
    a_rx_push_count_inc: assert property(@(posedge PCLK) disable iff(!PRESETn) (rx_push_valid && !rx_full_w && !rx_pop_this_cycle) |=> rx_count == $past(rx_count) + 1)
    else `SPI_ASSERT_FAIL("a_rx_push_count_inc")
    a_rx_pop_count_dec: assert property(@(posedge PCLK) disable iff(!PRESETn) (rx_pop_this_cycle && !(rx_push_valid && !rx_full_w) && rx_count != 0) |=> rx_count == $past(rx_count) - 1)
    else `SPI_ASSERT_FAIL("a_rx_pop_count_dec")
    a_tx_overflow_detect: assert property(@(posedge PCLK) disable iff(!PRESETn) (tx_push_valid && tx_full_w) |-> tx_push_dropped)
    else `SPI_ASSERT_FAIL("a_tx_overflow_detect")
    a_interrupt_event_set: assert property(@(posedge PCLK) disable iff(!PRESETn) (event_mask != 0) |=> ((int_stat & $past(event_mask)) == $past(event_mask)))
    else `SPI_ASSERT_FAIL("a_interrupt_event_set")
    a_int_w1c_clear: assert property(@(posedge PCLK) disable iff(!PRESETn) (apb_write && PADDR == OFF_INT_STAT) |=> ((int_stat & ($past(PWDATA[4:0]) & ~$past(event_mask))) == 0))
    else `SPI_ASSERT_FAIL("a_int_w1c_clear")
    a_ctrl_disable_flush: assert property(@(posedge PCLK) disable iff(!PRESETn) (apb_write && PADDR == OFF_CTRL && !PWDATA[0]) |-> ##2 (tx_count == 0 && rx_count == 0))
    else `SPI_ASSERT_FAIL("a_ctrl_disable_flush")
    a_irq_equation: assert property(@(posedge PCLK) disable iff(!PRESETn) IRQ == |(int_stat & int_en))
    else `SPI_ASSERT_FAIL("a_irq_equation")
    a_ss_equation: assert property(@(posedge PCLK) disable iff(!PRESETn) SS_n == (~ss_en | ss_val))
    else `SPI_ASSERT_FAIL("a_ss_equation")
    c_ctrl_write: cover property(@(posedge PCLK) disable iff(!PRESETn) apb_write && PADDR == OFF_CTRL);

    c_reserved_read: cover property(@(posedge PCLK) disable iff(!PRESETn) apb_read && PADDR >= 8'h24);
    c_tx_disabled_write: cover property(@(posedge PCLK) disable iff(!PRESETn) apb_write && PADDR == OFF_TX_DATA && !ctrl_en);
    c_tx_overflow: cover property(@(posedge PCLK) disable iff(!PRESETn) tx_push_dropped);
    c_rx_full_event: cover property(@(posedge PCLK) disable iff(!PRESETn) rx_push_valid && !rx_full_w && rx_count == 4'd7);
    c_rx_overflow_event: cover property(@(posedge PCLK) disable iff(!PRESETn) rx_push_valid && rx_full_w);
    c_tx_empty_event: cover property(@(posedge PCLK) disable iff(!PRESETn) tx_pop && tx_count == 4'd1);
    
    c_done_event: cover property(@(posedge PCLK) disable iff(!PRESETn) transfer_done_pulse);
    c_w1c_write: cover property(@(posedge PCLK) disable iff(!PRESETn) apb_write && PADDR == OFF_INT_STAT);
endmodule

module spi_core_sva(
    input wire PCLK,
    input wire PRESETn,
    input wire cfg_en,
    input wire cfg_mstr,
    input wire [1:0] cfg_mode,
    input wire cfg_lsb_first,
    input wire cfg_loopback,
    input wire [1:0] cfg_width,
    input wire [15:0] cfg_clk_div,
    input wire [7:0] cfg_delay,
    input wire [31:0] tx_word,
    input wire tx_empty,
    input wire [3:0] ss_n_drive,
    input wire tx_pop,
    input wire rx_push_valid,
    input wire transfer_done_pulse,
    input wire busy,
    input wire SCLK,
    input wire MOSI,
    input wire [1:0] state,
    input wire [1:0] xfer_mode,
    input wire xfer_lsb_first,
    input wire [1:0] xfer_width,
    input wire [15:0] xfer_div,
    input wire [5:0] bit_cnt,
    input wire [16:0] sclk_cnt,
    input wire [8:0] gap_cnt
);
    function automatic bit is_sample_edge(input bit old_sclk, input bit new_sclk, input bit [1:0] mode);
        bit leading;
        leading = (old_sclk == mode[1]) && (new_sclk != mode[1]);
        is_sample_edge = (mode[0] == 1'b0) ? leading : !leading;
    endfunction
    function automatic bit first_tx_bit(input bit [31:0] word, input bit [1:0] width, input bit lsb_first);
        if (lsb_first) first_tx_bit = word[0];
        else case (width)
            2'b00: first_tx_bit = word[7];
            2'b01: first_tx_bit = word[15];
            default: first_tx_bit = word[31];
        endcase
    endfunction

    a_core_reset: assert property(@(posedge PCLK) !PRESETn |-> (!busy && state == 0 && SCLK == 0 && MOSI == 0 && bit_cnt == 0 && sclk_cnt == 0 && gap_cnt == 0))
    else `SPI_ASSERT_FAIL("a_core_reset")
    a_start_preconditions: assert property(@(posedge PCLK) disable iff(!PRESETn) tx_pop |-> ($past(cfg_en) && $past(cfg_mstr) && !$past(tx_empty) && $past(ss_n_drive) != 4'hf))
    else `SPI_ASSERT_FAIL("a_start_preconditions")
    a_start_latches_cfg: assert property(@(posedge PCLK) disable iff(!PRESETn) tx_pop |-> (xfer_mode == $past(cfg_mode) && xfer_lsb_first == $past(cfg_lsb_first) && xfer_width == $past(cfg_width) && xfer_div == $past(cfg_clk_div)))
    else `SPI_ASSERT_FAIL("a_start_latches_cfg")
    a_start_sets_busy: assert property(@(posedge PCLK) disable iff(!PRESETn) tx_pop |-> busy)
    else `SPI_ASSERT_FAIL("a_start_sets_busy")
    a_cpha0_first_bit: assert property(@(posedge PCLK) disable iff(!PRESETn) (tx_pop && !$past(cfg_mode[0])) |-> MOSI == first_tx_bit($past(tx_word), $past(cfg_width), $past(cfg_lsb_first)))
    else `SPI_ASSERT_FAIL("a_cpha0_first_bit")
    a_idle_sclk: assert property(@(posedge PCLK) disable iff(!PRESETn) (!busy && !$past(busy) && cfg_mode == $past(cfg_mode)) |-> SCLK == cfg_mode[1])
    else `SPI_ASSERT_FAIL("a_idle_sclk")
    a_busy_nonidle: assert property(@(posedge PCLK) disable iff(!PRESETn) busy |-> state != 0)
    else `SPI_ASSERT_FAIL("a_busy_nonidle")
    a_busy_ss_asserted: assert property(@(posedge PCLK) disable iff(!PRESETn) busy |-> ss_n_drive != 4'hf)
    else `SPI_ASSERT_FAIL("a_busy_ss_asserted")
    a_config_latched: assert property(@(posedge PCLK) disable iff(!PRESETn) (busy && $past(busy)) |-> ($stable(xfer_mode) && $stable(xfer_lsb_first) && $stable(xfer_width) && $stable(xfer_div)))
    else `SPI_ASSERT_FAIL("a_config_latched")
    a_rx_push_done: assert property(@(posedge PCLK) disable iff(!PRESETn) rx_push_valid |-> transfer_done_pulse)
    else `SPI_ASSERT_FAIL("a_rx_push_done")
    a_done_pushes_rx: assert property(@(posedge PCLK) disable iff(!PRESETn) transfer_done_pulse |-> rx_push_valid)
    else `SPI_ASSERT_FAIL("a_done_pushes_rx")
    a_done_state: assert property(@(posedge PCLK) disable iff(!PRESETn) transfer_done_pulse |-> state inside {2'd0, 2'd3})
    else `SPI_ASSERT_FAIL("a_done_state")
    a_gap_idle_sclk: assert property(@(posedge PCLK) disable iff(!PRESETn) state == 2'd3 |-> (SCLK == xfer_mode[1] && gap_cnt != 0))
    else `SPI_ASSERT_FAIL("a_gap_idle_sclk")
    a_shift_bit_count: assert property(@(posedge PCLK) disable iff(!PRESETn) state == 2'd1 |-> (bit_cnt inside {[1:32]}))
    else `SPI_ASSERT_FAIL("a_shift_bit_count")
    a_div_counter_range: assert property(@(posedge PCLK) disable iff(!PRESETn) busy |-> sclk_cnt <= {1'b0, xfer_div})
    else `SPI_ASSERT_FAIL("a_div_counter_range")
    a_sclk_terminal_count: assert property(@(posedge PCLK) disable iff(!PRESETn) (busy && SCLK != $past(SCLK)) |-> ($past(sclk_cnt) == {1'b0, $past(xfer_div)}))
    else `SPI_ASSERT_FAIL("a_sclk_terminal_count")
    a_mosi_sample_stable: assert property(@(posedge PCLK) disable iff(!PRESETn) (state == 2'd1 && SCLK != $past(SCLK) && is_sample_edge($past(SCLK), SCLK, xfer_mode)) |-> MOSI == $past(MOSI))
    else `SPI_ASSERT_FAIL("a_mosi_sample_stable")

    c_start_mode0: cover property(@(posedge PCLK) disable iff(!PRESETn) tx_pop && xfer_mode == 0);
    c_start_mode1: cover property(@(posedge PCLK) disable iff(!PRESETn) tx_pop && xfer_mode == 1);
    c_start_mode2: cover property(@(posedge PCLK) disable iff(!PRESETn) tx_pop && xfer_mode == 2);
    c_start_mode3: cover property(@(posedge PCLK) disable iff(!PRESETn) tx_pop && xfer_mode == 3);
    c_width8: cover property(@(posedge PCLK) disable iff(!PRESETn) tx_pop && xfer_width == 0);
    c_width16: cover property(@(posedge PCLK) disable iff(!PRESETn) tx_pop && xfer_width == 1);
    c_width32: cover property(@(posedge PCLK) disable iff(!PRESETn) tx_pop && xfer_width inside {2,3});
    c_cfg_change_while_busy: cover property(@(posedge PCLK) disable iff(!PRESETn) busy && (!$stable(cfg_mode) || !$stable(cfg_lsb_first) || !$stable(cfg_width) || !$stable(cfg_clk_div)));
    c_gap_state: cover property(@(posedge PCLK) disable iff(!PRESETn) state == 2'd3);
endmodule

`undef SPI_ASSERT_FAIL

`endif
