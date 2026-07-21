MAKE := make
SIMULATOR ?= questa
SEED ?= 0
TEST ?= full_regression_test
WAVES ?= 0
PROJ_ROOT ?= ..
HARNESS ?= $(PROJ_ROOT)/harness
STUDENT_TB ?= .
DUT_SRCS ?= \
  $(PROJ_ROOT)/golden_rtl/spi_core.sv \
  $(PROJ_ROOT)/golden_rtl/apb_regfile.sv \
  $(PROJ_ROOT)/golden_rtl/spi_master.sv
DUT_SRC ?=
EFF_DUT_SRCS = $(if $(strip $(DUT_SRC)),$(DUT_SRC),$(DUT_SRCS))
BONUS_TEST ?= ral_hw_reset_test
ENV_SRCS = \
  $(STUDENT_TB)/env/apb_agent_pkg.sv \
  $(STUDENT_TB)/env/spi_agent_pkg.sv \
  $(STUDENT_TB)/env/spi_pkg.sv
SEQ_SRCS = $(STUDENT_TB)/sequences/spi_seq_pkg.sv
TEST_SRCS = $(STUDENT_TB)/tests/spi_test_pkg.sv
ASSERT_SRCS = $(STUDENT_TB)/assertions/spi_sva.sv
TB_SRCS = $(STUDENT_TB)/tb/tb_top.sv
INC_DIRS = +incdir+$(HARNESS) +incdir+$(STUDENT_TB) +incdir+$(STUDENT_TB)/env +incdir+$(STUDENT_TB)/sequences +incdir+$(STUDENT_TB)/tests +incdir+$(STUDENT_TB)/tb +incdir+$(STUDENT_TB)/assertions
REGRESSION_TESTS = \
  full_regression_test

REGRESSION_SEEDS ?= 5

ifeq ($(SIMULATOR),questa)
VLOG_FLAGS = -sv -timescale=1ns/1ps +acc=rn +define+SIM +UVM_NO_RELNOTES -L mtiUvm $(INC_DIRS)
COV_FLAG = +cover=bcestf
VSIM_BASE = vsim -coverage -c -L mtiUvm work.tb_top
VSIM_DO = -do "coverage save -onexit build/cov_$(TEST)_$(SEED).ucdb; run -all; quit -f"

compile:
	@mkdir -p build
	@if [ ! -d work ]; then vlib work; fi
	vlog $(VLOG_FLAGS) $(COV_FLAG) \
	   $(HARNESS)/apb_if.sv \
	   $(HARNESS)/spi_if.sv \
	   $(EFF_DUT_SRCS) \
	   $(HARNESS)/dut_wrapper.sv \
	   $(ASSERT_SRCS) \
	   $(ENV_SRCS) \
	   $(SEQ_SRCS) \
	   $(TEST_SRCS) \
	   $(TB_SRCS)

run: compile
	$(VSIM_BASE) $(VSIM_DO) +UVM_TESTNAME=$(TEST) +TESTNAME=$(TEST) +SEED=$(SEED) +UVM_NO_RELNOTES $(if $(filter 1,$(WAVES)),-wlf build/waves_$(TEST)_$(SEED).wlf,)

run_nocompile:
	$(VSIM_BASE) $(VSIM_DO) +UVM_TESTNAME=$(TEST) +TESTNAME=$(TEST) +SEED=$(SEED) +UVM_NO_RELNOTES $(if $(filter 1,$(WAVES)),-wlf build/waves_$(TEST)_$(SEED).wlf,)

run_bonus: compile
	vsim -c -L mtiUvm work.tb_top -do "run -all; quit -f" +UVM_TESTNAME=$(BONUS_TEST) +TESTNAME=$(BONUS_TEST) +SEED=$(SEED) +UVM_NO_RELNOTES

regress: compile
	@mkdir -p build
	@for t in $(REGRESSION_TESTS); do \
	  echo "=== Running $$t for $(REGRESSION_SEEDS) seeds ==="; \
	  for s in `seq 1 $(REGRESSION_SEEDS)`; do \
	    $(MAKE) -s run_nocompile TEST=$$t SEED=$$s WAVES=0 > build/log_$${t}_$${s}.log 2>&1; \
	  done; \
	done
	-vcover merge -out build/merged.ucdb build/cov_*.ucdb

cov:
	@if [ -f build/merged.ucdb ]; then \
	  vcover report -details build/merged.ucdb > coverage_report.txt; \
	  echo "Coverage report: coverage_report.txt"; \
	else \
	  echo "No merged.ucdb - run make regress first"; exit 1; \
	fi

clean:
	rm -rf work build *.wlf *.vstf *.ucdb transcript coverage_report.txt
endif

