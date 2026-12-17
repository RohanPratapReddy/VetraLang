#!/bin/sh
# 00: what this machine has. Read the output before the rest.
cd "$(dirname "$0")/../../.." || exit 2
echo "repo: $(pwd)  branch: $(git branch --show-current)"
echo "--- gpu"; command -v nvidia-smi >/dev/null && nvidia-smi --query-gpu=name,memory.total,driver_version,compute_cap --format=csv || echo "FAIL no nvidia-smi: no driver"
echo "--- libcuda"; ldconfig -p 2>/dev/null | grep -E "libcuda\.so" || echo "FAIL libcuda not found (dlopen will answer: no driver, exit 1)"
echo "--- toolkit (optional, for ptxas)"; command -v ptxas || echo "no ptxas: step 03 only loads the PTX through the driver"
echo "--- cpus"; nproc
