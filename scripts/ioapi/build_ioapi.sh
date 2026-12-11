#!/usr/bin/env bash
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

set -e

M3LIB="${M3LIB:-/opt/lib}"

# Build ioapi
IOAPI_VERSION="3.1"
IOAPI_DIR="${IOAPI_DIR:-$M3LIB/ioapi_$IOAPI_VERSION}"
IOAPI_TAR="ioapi-${IOAPI_VERSION}.tar.gz"
# Recorded checksum: the build fails rather than changes if the upstream file does
IOAPI_SHA256="d0a3480c80fcf4977133d36e55845594e58ce479661866e24bebc17a2c02c7e6"

# path to this script and its parent folder
LIB_IOAPI_DIR="$( cd -- "$(dirname "$0")" >/dev/null 2>&1 ; pwd -P )"

# fetch ioapi source and extract it
# cmascenter.org's certificate chains to an emSign root that Ubuntu's
# ca-certificates no longer ships, so wget can't verify it (#15). Skipping the
# check is safe because the SHA-256 check below rejects any file but the one
# we recorded. Revert to checking the certificate once the chain verifies again.
wget -nv --no-check-certificate https://www.cmascenter.org/ioapi/download/ioapi-${IOAPI_VERSION}.tar.gz  -O ${IOAPI_TAR}
echo "${IOAPI_SHA256}  ${IOAPI_TAR}" | sha256sum --check -
mkdir -p "${IOAPI_DIR}"
tar -xzvf ${IOAPI_TAR} -C "${IOAPI_DIR}"
rm ${IOAPI_TAR}

cd "${IOAPI_DIR}"

# Copy in Makefile template
# This uses the correct configuration for the built NetCDF library
cp "${LIB_IOAPI_DIR}"/Makefile Makefile
cp "${LIB_IOAPI_DIR}"/Makeinclude.* ioapi/

# Set the binary architecture in $BIN, this will be used by the ioapi Makefile
ARCH=$(uname -m)
BLD_OS=$(/bin/uname -s)
compiler_ext=gfort
export BIN=${BLD_OS}_${ARCH}${compiler_ext}
mkdir -p $BIN

# Build ioapi
make configure
make
