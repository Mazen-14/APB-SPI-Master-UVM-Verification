class full_regression_test extends spi_base_test;
    `uvm_component_utils(full_regression_test)
    function new(string name, uvm_component parent); super.new(name, parent); endfunction
    function int current_errors();
        return uvm_report_server::get_server().get_severity_count(UVM_ERROR) + env.sb.error_count;
    endfunction
    task reset_between_tests();
        spi_base_vseq rst;
        rst = spi_base_vseq::type_id::create("rst");
        rst.env = env;
        rst.hard_reset();
    endtask
    task run_subtest(string test_name, spi_base_vseq seq);
        int before_errors;
        int after_errors;
        before_errors = current_errors();
        seq.env = env;
        seq.start(env.vseqr);
        reset_between_tests();
        after_errors = current_errors();
        if (after_errors == before_errors) $display("[TEST_PASSED] %s", test_name);
        else $display("[TEST_FAILED] %s errors=%0d", test_name, after_errors - before_errors);
    endtask
    task run_phase(uvm_phase phase);
        phase.raise_objection(this);
        run_subtest("sanity_test", sanity_vseq::type_id::create("sanity_seq"));
        run_subtest("reg_access_test", reg_access_vseq::type_id::create("reg_access_seq"));
        run_subtest("mode_coverage_test", mode_coverage_vseq::type_id::create("mode_coverage_seq"));
        run_subtest("width_coverage_test", width_coverage_vseq::type_id::create("width_coverage_seq"));
        run_subtest("fifo_stress_test", fifo_stress_vseq::type_id::create("fifo_stress_seq"));
        run_subtest("interrupt_test", interrupt_vseq::type_id::create("interrupt_seq"));
        run_subtest("clk_div_corner_test", clk_div_corner_vseq::type_id::create("clk_div_corner_seq"));
        run_subtest("loopback_test", loopback_vseq::type_id::create("loopback_seq"));
        run_subtest("delay_transfer_test", delay_transfer_vseq::type_id::create("delay_transfer_seq"));
        run_subtest("error_injection_test", error_injection_vseq::type_id::create("error_injection_seq"));
        run_subtest("reset_flush_test", reset_flush_vseq::type_id::create("reset_flush_seq"));
        run_subtest("ss_ctrl_test", ss_ctrl_vseq::type_id::create("ss_ctrl_seq"));
        run_subtest("config_latch_test", config_latch_vseq::type_id::create("config_latch_seq"));
        run_subtest("apb_protocol_test", apb_protocol_vseq::type_id::create("apb_protocol_seq"));
        run_subtest("randomized_stress_test", randomized_stress_vseq::type_id::create("randomized_stress_seq"));
        phase.drop_objection(this);
    endtask
endclass
