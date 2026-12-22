#!/bin/bash
# Downloads MacKernelSDK at the version PercentualeReale was built with.
set -euo pipefail
H="$(cd "$(dirname "$0")" && pwd)"
if [ ! -d "$H/deps/MacKernelSDK" ]; then
  git clone -q https://github.com/acidanthera/MacKernelSDK.git "$H/deps/MacKernelSDK"
  git -C "$H/deps/MacKernelSDK" checkout -q 05094e5
fi
echo "MacKernelSDK 05094e5 ready. Now: ./kext/build.sh"
