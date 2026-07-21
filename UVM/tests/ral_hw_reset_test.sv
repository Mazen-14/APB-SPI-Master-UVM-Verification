class ral_hw_reset_test extends uvm_test;
    `uvm_component_utils(ral_hw_reset_test)
    function new(string name = "ral_hw_reset_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction
    task run_phase(uvm_phase phase);
        phase.raise_objection(this);
            $display("[TEST_SKIPPED] ral_hw_reset_test");
        phase.drop_objection(this);
    endtask
endclass
