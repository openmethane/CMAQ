# Changes from upstream CMAQ

This fork is US EPA [CMAQ 5.0.2](https://github.com/USEPA/CMAQ/tree/5.0.2)
(the `usepa/5.0.2` branch here) with the changes below. MCIP in 5.0.2 is
version 4.2.

Moving to a newer CMAQ, or a newer MCIP, means starting from the new upstream
version and making these changes again. Changes that upstream has also made
can be dropped then, because the newer code already does what they do. Keep
this list up to date whenever you change upstream code: one row for each
change, saying where upstream made the same change, if it has.

`git diff usepa/5.0.2 main -- models scripts` shows all of it.

## Science and model code

| Change | Files | Why | In upstream |
| --- | --- | --- | --- |
| `CH4only` chemical mechanism, and its ICON and BCON profiles | `models/CCTM/MECHS/CH4only`, `models/{ICON,BCON}/prof_data/CH4only` (new) | Open Methane models methane only | No. Keep it |
| PARIO and STENEX replaced with the CMAQ 4.7.1 versions, moved out of `models/CCTM` | `models/PARIO`, `models/STENEX` | CMAQ-Adjoint builds against these versions | No. Keep it while CMAQ-Adjoint needs them |
| MCIP accepts WRF output from any version, not only V3 | `scripts/mcip/src/setup.f90` | Open Methane runs WRF 4 | MCIP 5.0 (CMAQ 5.3) accepts V3 and later |
| MCIP reads the urban fraction from `FRC_URB2D` when `FRC_URB` isn't there | `scripts/mcip/src/rdwrfem.f90` | WRF renamed the variable | MCIP 4.4 (CMAQ 5.2) reads `FRC_URB2D` |
| MCIP accepts USGS land use with lakes (28 categories), and converts lakes to water before building the land-water mask | `scripts/mcip/src/{getluse,luvars_mod,metinfo_mod,setup_wrfem,setup_mm5v3}.f90` ([#13](https://github.com/openmethane/CMAQ/issues/13)) | Open Methane's WRF domains use the WPS `usgs_lakes` land use, which MCIP 4.2 stopped on. real.exe already makes lake cells water in WRF output (with `surface_input_source = 1`), so the conversion only matters where land use still has category 28, as in upstream | Backported. MCIP 4.3 (CMAQ 5.1) converts lakes to water, and MCIP 5.0 (CMAQ 5.3) names the 28 categories (`lucatusgs28`, in `lucats_mod.f90`). `DLUSE` is described as `USGS28`, which CCTM 5.0.2 and CMAQ-Adjoint don't recognise. They only need to when `CTM_ABFLUX` or `CTM_MOSAIC` is on, which Open Methane doesn't use |

## Build

These change how the code is built, not what it computes.

| Change | Files | In upstream |
| --- | --- | --- |
| Build scripts and settings rewritten for gfortran, MPICH and the Docker and Debian builds | `scripts/config.cmaq`, `scripts/{bcon,icon}/bldit.*`, `scripts/build.sh`, `scripts/build/` | No |
| PARIO, STENEX and MCIP built by new scripts, replacing `bldit.pario` and `bldit.se*` | `scripts/{pario,stenex}/build_*.sh`, `scripts/mcip/build_mcip.sh` | No |
| MCIP `Makefile` no longer sets library paths, which come from `config.cmaq` | `scripts/mcip/src/Makefile` | No |
| I/O API 3.1 downloaded at build time, checked against a recorded SHA-256, and built with our `Makefile` and `Makeinclude` | `scripts/ioapi/` | Not part of CMAQ |

Making a change again on a newer upstream is easiest when the change copies
upstream's code. When backporting, take upstream's code as it is, and add a
dated entry starting "Open Methane:" to the revision history at the top of
each file, naming the upstream version it came from and the issue.
