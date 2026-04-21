#!/bin/bash
module load questa
set -e
cd "$(dirname "$0")"

echo "=== Compiling ==="
make compile

run_test() {
  local TNAME=$1
  local SEED=$2
  local TEST_TYPE=$3
  echo "--- Running $TNAME  seed=$SEED  type=$TEST_TYPE ---"
  vsim -64 -c -coverage -onfinish stop \
    -classdebug \
    -permit_unmatched_virtual_intf \
    -sv_seed ${SEED} \
    +TEST_TYPE=${TEST_TYPE} \
    optimized_debug_top_tb \
    -do "set IterationLimit 140000; \
         coverage attribute -name TESTNAME -value ${TNAME}; \
         coverage save -onexit ${TNAME}.ucdb; \
         run -all; quit -f" \
    -l ${TNAME}.log
}

echo "=== Running Tests ==="
run_test i2cmb_test              123456  base
run_test test_top                123456  base
run_test test_directed_fsmr      100     directed_fsmr
run_test test_directed_high      200     directed_high
run_test test_directed_rdack     300     directed_read_ack
run_test test_directed_data128   400     directed_data128
run_test test_directed_wb_gaps   500     directed_wb_gaps
run_test test_repeated_start     600     repeated_start
run_test test_abort              700     abort_test
run_test test_arb_lost_write     1       arb_lost_write
run_test test_arb_lost_rstart    2       arb_lost_rstart
run_test test_random_111         111     random
run_test test_random_222         222     random
run_test test_random_333         333     random

echo "=== Merging simulation UCDBs ==="
vcover merge merged_tests.ucdb \
  i2cmb_test.ucdb            \
  test_top.ucdb              \
  test_directed_fsmr.ucdb    \
  test_directed_high.ucdb    \
  test_directed_rdack.ucdb   \
  test_directed_data128.ucdb \
  test_directed_wb_gaps.ucdb \
  test_repeated_start.ucdb   \
  test_abort.ucdb            \
  test_arb_lost_write.ucdb   \
  test_arb_lost_rstart.ucdb  \
  test_random_111.ucdb       \
  test_random_222.ucdb       \
  test_random_333.ucdb

echo "=== Converting test plan ==="
xml2ucdb -format Excel -ucdbfilename test_plan.ucdb i2cmb_test_plan.xls

echo "=== Merging with test plan ==="
vcover merge regression.ucdb test_plan.ucdb merged_tests.ucdb

echo "=== Opening GUI ==="
vsim -viewcov regression.ucdb
