    class fifo_stress_vseq extends spi_base_vseq;
        `uvm_object_utils(fifo_stress_vseq)
        function new(string name = "fifo_stress_vseq"); super.new(name); endfunction
        task body();
            bit [31:0] rd, mosi;
            bit ok;
            int timeout;
            hard_reset();
            env.sb.clear_queues();
            configure(2'b00, 0, 2'b00, 0, 0, 0, 5'h1f);
            timeout = transfer_timeout(2'b00, 0, 0, 8);
            for (int i = 0; i < 8; i++) begin 
                spi_miso(32'h40+i); 
                apb_write(APB_TX_DATA, 32'h10+i); 
                env.cov.sample_fifo(i+1); 
            end
            apb_read(APB_STATUS, rd); 
            env.sb.check_bit("tx_full_after_8", 1, rd[1]);
            apb_write(APB_TX_DATA, 32'hff); 
            apb_read(APB_STATUS, rd); 
            env.sb.check_bit("tx_ovf_status", 1, rd[5]);
            set_ss(4'h1, 4'h0);
            env.sb.wait_mosi_count(8, timeout, env.spi_vif, "fifo");
            wait_idle(timeout, rd);
            for (int i = 0; i < 8; i++) begin 
                ok = env.sb.pop_mosi(mosi); 
                if (!ok) env.sb.fail("fifo_mosi_missing", $sformatf("%0d", i)); 
                else env.sb.check_masked($sformatf("fifo_mosi_%0d", i), 32'h10+i, mosi, 32'hff); 
            end
            apb_read(APB_STATUS, rd); 
            env.sb.check_bit("rx_full_after_8", 1, rd[3]);
            for (int i = 0; i < 8; i++) begin 
                apb_read(APB_RX_DATA, rd); 
                env.sb.check_rx($sformatf("fifo_rx_%0d", i), 32'h40+i, rd, 2'b00); 
            end
        endtask
    endclass

        class error_injection_vseq extends spi_base_vseq;
        `uvm_object_utils(error_injection_vseq)
        function new(string name = "error_injection_vseq"); super.new(name); endfunction
        task body();
            bit [31:0] rd;
            hard_reset();
            apb_read(APB_RX_DATA, rd); //empty read should return zero
            env.sb.check_equal("empty_rx", 0, rd); 
            apb_read(APB_STATUS, rd); //check empty read doesn't set overflow
            env.sb.check_bit("empty_read_no_ovf", 0, rd[6]);
            configure(2'b00, 0, 2'b00, 0, 0, 0, 5'h04); 
            for (int i = 0; i < 8; i++) apb_write(APB_TX_DATA, 32'h10+i); 
            apb_write(APB_TX_DATA, 32'h99); //overflow write
            apb_read(APB_STATUS, rd); 
            env.sb.check_bit("tx_overflow_status", 1, rd[5]);
            apb_write(8'h28, 32'h1234_5678); //write in undefined address
            apb_read(8'h28, rd); 
            env.sb.check_equal("reserved_28", 0, rd);
            hard_reset(); 
            apb_write(APB_TX_DATA, 32'h55); //tx data written before configuring so ctrl en = 0
            apb_write(APB_CTRL, ctrl(2'b00,0,0,2'b00)); // ctrl_en = 1 after writing so write is ignored
            set_ss(4'h1,4'h0); 
            repeat(16)@(posedge env.apb_vif.pclk); 
            apb_read(APB_STATUS, rd); 
            env.sb.check_bit("disabled_tx_ignored", 1, rd[2]); //fifo is empty
            apb_write(APB_CTRL, ctrl(2'b00,0,0,2'b11)); 
            apb_read(APB_CTRL, rd); 
            env.sb.check_equal("illegal_width_readback", ctrl(2'b00,0,0,2'b11), rd);
        endtask
    endclass

