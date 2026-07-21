package spi_pkg;
    import uvm_pkg::*;
    `include "uvm_macros.svh"
    import apb_agent_pkg::*;
    import spi_agent_pkg::*;
    `uvm_analysis_imp_decl(_apb)
    `uvm_analysis_imp_decl(_spi)
    `uvm_analysis_imp_decl(_spi_cov)
    `include "ref_model.sv"
    `include "scoreboard.sv"
    `include "coverage.sv"
    `include "spi_env.sv"
endpackage
