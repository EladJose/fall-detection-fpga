#!/usr/bin/env bash
# Runs the fall-sequence testbench with GHDL.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
opts="--std=08 -fsynopsys -frelaxed --workdir=build"
ghdl -a $opts rtl/common_pkg.vhd rtl/debounce.vhd rtl/debounce_rst.vhd \
    rtl/ov7670_capture.vhd rtl/vga_controller.vhd sim/models.vhd rtl/top.vhd \
    tb/fall_sequence_tb.vhd
ghdl --elab-run $opts fall_sequence_tb --ieee-asserts=disable
