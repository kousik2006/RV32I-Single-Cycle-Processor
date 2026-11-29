IVERILOG ?= iverilog
VVP ?= vvp
RTL := $(wildcard rtl/*.v)
TESTS := alu_tb pc_tb rv32i_core_tb

.PHONY: test
test: $(addprefix build/,$(TESTS)) | waves
	@set -e; for test in $(TESTS); do $(VVP) build/$$test; done

build/%: tb/%.v $(RTL) | build
	$(IVERILOG) -g2012 -s $* -o $@ $(RTL) $<

build waves:
	mkdir -p $@
