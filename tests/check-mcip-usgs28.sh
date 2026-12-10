#!/bin/bash
#
# Copyright 2026 The Superpower Institute
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#
# Check MCIP's GRIDCRO2D output for the USGS-with-lakes fixture
# (tests/test-data/wrf-usgs28, made by tests/make-usgs28-fixture.py): lakes
# must become water (category 16), in the dominant land use, the land-water
# mask and the land use fractions.
#
# Usage: check-mcip-usgs28.sh <GRIDCRO2D file>

set -e

GRIDCRO2D="$1"
failed=0

fail() {
  echo "FAILED: check-mcip-usgs28 - $*"
  failed=1
}

# Print a variable's values from the file, one per line, in ncdump's order
# (row by row, 0-based index = row * NCOLS + col).
values() {
  ncdump -v "$1" "$GRIDCRO2D" \
    | sed -n "/^ $1 =/,/;/p" \
    | sed -e "s/^ $1 =//" -e 's/[;[:space:]]//g' \
    | tr ',' '\n' \
    | grep -v '^$'
}

NCOLS=$(ncdump -h "$GRIDCRO2D" | sed -n 's/^.*:NCOLS = \([0-9]*\) ;/\1/p')
NUM_LU=$(ncdump -h "$GRIDCRO2D" | grep -c 'float LUFRAC_')

# The fixture's lake cells, as "row col water-fraction expected-category" in
# MCIP's output grid (WRF's grid less 2 cells on each side).
LAKE_CELLS="4 4 1.0 16
6 2 0.6 16
8 7 0.3 10"

if [ "$NUM_LU" -ne 28 ]; then
  fail "expected 28 land use fractions, found $NUM_LU"
fi

if ! ncdump -h "$GRIDCRO2D" | grep -q 'DLUSE:var_desc = ".*USGS28'; then
  fail "DLUSE is not described as USGS28"
fi

if values DLUSE | grep -qx '28'; then
  fail "a cell has dominant land use 28 (lake)"
fi

if values LUFRAC_28 | grep -qvx '0'; then
  fail "a cell has a nonzero lake fraction (LUFRAC_28)"
fi

dluse=$(values DLUSE)
lwmask=$(values LWMASK)
water=$(values LUFRAC_16)

while read -r row col frac category; do
  n=$((row * NCOLS + col + 1))
  cell_dluse=$(sed -n "${n}p" <<< "$dluse")
  cell_lwmask=$(sed -n "${n}p" <<< "$lwmask")
  cell_water=$(sed -n "${n}p" <<< "$water")
  expected_lwmask=$([ "$category" -eq 16 ] && echo 0 || echo 1)

  [ "$cell_dluse" -eq "$category" ] \
    || fail "cell ($row, $col) has DLUSE $cell_dluse, expected $category"
  [ "$cell_lwmask" -eq "$expected_lwmask" ] \
    || fail "cell ($row, $col) has LWMASK $cell_lwmask, expected $expected_lwmask"
  awk -v a="$cell_water" -v b="$frac" 'BEGIN { exit !((a - b) ^ 2 < 1e-10) }' \
    || fail "cell ($row, $col) has LUFRAC_16 $cell_water, expected $frac"
done <<< "$LAKE_CELLS"

# Every cell's land use fractions add up to 1.
fractions=()
for lu in $(seq -w 1 "$NUM_LU"); do
  fractions+=("<(values LUFRAC_$lu)")
done
bad_sums=$(eval paste -d+ "${fractions[@]}" \
  | awk '{ n = split($0, f, "+"); s = 0; for (i = 1; i <= n; i++) s += f[i];
           if ((s - 1) ^ 2 > 1e-10) print NR ": " s }')
if [ -n "$bad_sums" ]; then
  fail "land use fractions don't add up to 1 in cells (1-based index: sum): $bad_sums"
fi

if [ "$failed" -ne 0 ]; then
  exit 1
fi
echo "PASSED: check-mcip-usgs28"
