# Changes from upstream CMAQ

This fork is US EPA [CMAQ 5.0.2](https://github.com/USEPA/CMAQ/tree/5.0.2)
(the `usepa/5.0.2` branch here) with the changes below, except for MCIP.

MCIP in `scripts/mcip` is upstream MCIP 5.5, from the CMAQ tag
[`CMAQv5.5_2Oct2024`](https://github.com/USEPA/CMAQ/tree/CMAQv5.5_2Oct2024/PREP/mcip),
unmodified apart from `build_mcip.sh`, which is ours
([#17](https://github.com/openmethane/CMAQ/issues/17)). To check, fetch the tag
with `git fetch usepa tag CMAQv5.5_2Oct2024` and run:

```bash
git diff CMAQv5.5_2Oct2024:PREP/mcip HEAD:scripts/mcip
```

MCIP is the same in every CMAQ 5.5 tag up to `CMAQv5.5.0.4_08Oct2026`.

Don't patch MCIP. To get a fix, move to the newer upstream MCIP that has it.
Backport upstream's code only when upgrading isn't an option, and then add a
row below for each backported change, which the diff above will also show.

For USGS land use with lakes (28 categories), MCIP describes `DLUSE` as
`USGS28`, which CCTM 5.0.2 and CMAQ-Adjoint don't recognise. They only need
to when `CTM_ABFLUX` or `CTM_MOSAIC` is on, which Open Methane doesn't use.

Moving to a newer CMAQ, or a newer MCIP, means starting from the new upstream
version and making these changes again. Changes that upstream has also made
can be dropped then, because the newer code already does what they do. Keep
this list up to date whenever you change upstream code: one row for each
change, saying where upstream made the same change, if it has.

`git diff usepa/5.0.2 main -- models scripts ':!scripts/mcip'` shows the
rest, apart from `scripts/mcip/build_mcip.sh`.

## Science and model code

| Change | Files | Why | In upstream |
| --- | --- | --- | --- |
| `CH4only` chemical mechanism, and its ICON and BCON profiles | `models/CCTM/MECHS/CH4only`, `models/{ICON,BCON}/prof_data/CH4only` (new) | Open Methane models methane only | No. Keep it |
| PARIO and STENEX replaced with the CMAQ 4.7.1 versions, moved out of `models/CCTM` | `models/PARIO`, `models/STENEX` | CMAQ-Adjoint builds against these versions | No. Keep it while CMAQ-Adjoint needs them |

## Build

These change how the code is built, not what it computes.

| Change | Files | In upstream |
| --- | --- | --- |
| Build scripts and settings rewritten for gfortran, MPICH and the Docker and Debian builds | `scripts/config.cmaq`, `scripts/{bcon,icon}/bldit.*`, `scripts/build.sh`, `scripts/build/` | No |
| PARIO, STENEX and MCIP built by new scripts, replacing `bldit.pario` and `bldit.se*`. `build_mcip.sh` passes the compiler, flags and libraries to upstream's MCIP `Makefile` on the `make` command line, so the `Makefile` stays as it is | `scripts/{pario,stenex}/build_*.sh`, `scripts/mcip/build_mcip.sh` | No |
| I/O API 3.1 downloaded at build time, checked against a recorded SHA-256, and built with our `Makefile` and `Makeinclude` | `scripts/ioapi/` | Not part of CMAQ |

Making a change again on a newer upstream is easiest when the change copies
upstream's code. When backporting, take upstream's code as it is, and add a
dated entry starting "Open Methane:" to the revision history at the top of
each file, naming the upstream version it came from and the issue.
