# /// script
# requires-python = ">=3.11"
# dependencies = ["netCDF4==1.7.2", "numpy==2.2.6"]
# ///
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
"""Make the USGS-with-lakes (28-category) WRF fixture from the 24-category one.

The fixture in tests/test-data/wrf-usgs28 is not a WRF run. This script copies
tests/test-data/wrf, makes it 28-category USGS land use with lakes, and adds
lake cells by hand:

- NUM_LAND_CAT = 28 and ISLAKE = 28, and LANDUSEF has 28 categories.
- As real.exe does when ISLAKE is set (WRF 4.5.1,
  dyn_em/module_initialize_real.F), each lake fraction is added to water (16)
  and the lake fraction is set to 0.
- Where lake was the dominant category, LU_INDEX is 28, LANDMASK 0, XLAND 2
  and LAKEMASK 1. real.exe doesn't write this: with surface_input_source = 1
  it recomputes LU_INDEX from the fractions after moving the lake into water,
  so those cells would already be 16. The cells are there to test that MCIP
  converts lakes to water, as upstream MCIP does, if LU_INDEX does have 28.

Run it from the repository root with `uv run tests/make-usgs28-fixture.py`.
"""

from pathlib import Path

import netCDF4
import numpy as np

SRC_DIR = Path("tests/test-data/wrf")
DST_DIR = Path("tests/test-data/wrf-usgs28")
FILES = ["WRFOUT_d01_2022-12-07T0000Z.nc", "WRFOUT_d01_2022-12-07T0100Z.nc"]

NUM_LAND_CAT = 28
WATER = 16  # 1-based USGS category numbers
LAKE = 28

# (south_north, west_east) of each changed cell and the fraction of it that is
# lake in the geogrid data. All are inside the area MCIP keeps with BTRIM = 1.
LAKE_CELLS = {
    (6, 6): 1.0,  # all lake: LU_INDEX 28, water fraction 1
    (8, 4): 0.6,  # mostly lake: LU_INDEX 28, water fraction 0.6
    (10, 9): 0.3,  # some lake: LU_INDEX unchanged, water fraction 0.3
}


def lake_landuse(landusef, lu_index):
    """Return (LANDUSEF, LU_INDEX, lake_dominant) with the LAKE_CELLS added."""
    frac = np.zeros((NUM_LAND_CAT,) + landusef.shape[1:], dtype=landusef.dtype)
    frac[: landusef.shape[0]] = landusef
    lu = lu_index.copy()
    dominant = np.zeros(lu.shape, dtype=bool)
    for (j, i), lake in LAKE_CELLS.items():
        # geogrid: lake takes its share of the cell from every other category
        frac[:, j, i] *= 1.0 - lake
        frac[LAKE - 1, j, i] = lake
        if np.argmax(frac[:, j, i]) == LAKE - 1:
            lu[j, i] = LAKE
            dominant[j, i] = True
        # as real.exe does: lake fraction moves into water
        frac[WATER - 1, j, i] += frac[LAKE - 1, j, i]
        frac[LAKE - 1, j, i] = 0.0
    return frac, lu, dominant


def copy_with_lakes(src_path, dst_path):
    with netCDF4.Dataset(src_path) as src, netCDF4.Dataset(
        dst_path, "w", format=src.data_model
    ) as dst:
        for name, dim in src.dimensions.items():
            size = NUM_LAND_CAT if name == "land_cat_stag" else len(dim)
            dst.createDimension(name, None if dim.isunlimited() else size)

        attrs = {a: src.getncattr(a) for a in src.ncattrs()}
        attrs["NUM_LAND_CAT"] = np.int32(NUM_LAND_CAT)
        attrs["ISLAKE"] = np.int32(LAKE)
        dst.setncatts(attrs)

        landusef, lu_index, dominant = lake_landuse(
            src["LANDUSEF"][0], src["LU_INDEX"][0]
        )

        for name, var in src.variables.items():
            filters = var.filters() or {}
            out = dst.createVariable(
                name,
                var.datatype,
                var.dimensions,
                zlib=bool(filters.get("zlib")),
                complevel=filters.get("complevel") or 4,
                shuffle=bool(filters.get("shuffle")),
            )
            out.setncatts({a: var.getncattr(a) for a in var.ncattrs()})
            data = var[:]
            if name == "LANDUSEF":
                data = landusef[np.newaxis]
            elif name == "LU_INDEX":
                data = lu_index[np.newaxis]
            elif name == "LANDMASK":
                data[0][dominant] = 0
            elif name == "XLAND":
                data[0][dominant] = 2
            out[:] = data

        lakemask = dst.createVariable(
            "LAKEMASK", "f4", ("Time", "south_north", "west_east"), zlib=True
        )
        lakemask.setncatts(
            {
                "FieldType": np.int32(104),
                "MemoryOrder": "XY ",
                "description": "LAKEMASK (1 FOR LAKE, 0 FOR NON-LAKE)",
                "units": "",
                "stagger": "",
                "coordinates": "XLONG XLAT XTIME",
            }
        )
        lakemask[:] = (lu_index == LAKE).astype("f4")[np.newaxis]


def main():
    DST_DIR.mkdir(parents=True, exist_ok=True)
    for name in FILES:
        copy_with_lakes(SRC_DIR / name, DST_DIR / name)
        print(f"wrote {DST_DIR / name}")


if __name__ == "__main__":
    main()
