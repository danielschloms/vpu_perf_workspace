#!/usr/bin/env bash
#
# Build the Verilator model of Ara (CVA6 + Ara vector unit) with an instruction
# trace, using Ara's own Verilator (rtl/ara/ara/install/verilator) and bender.
#
# Mirrors the `verilate` target of rtl/ara/ara/hardware/Makefile, except:
#   - tb/ara_tb_verilator.sv is replaced by rtl/ara/tb/ara_tb_verilator.sv
#     (same module, plus the +itrace=<file> instruction trace),
#   - no --hierarchical (the trace references signals inside CVA6),
#   - output in rtl/ara/build/<config>/Vara_tb_verilator.
#
# Usage: scripts/build_ara_verilator.sh [--config <name>] [--jobs <n>] [--trace]
#   --config   Ara configuration in rtl/ara/ara/config/<name>.mk [default: 2_lanes]
#   --trace    enable FST waveform support (-t at runtime)
#
# One-time setup (done once per checkout):
#   cd rtl/ara/ara && git submodule update --init toolchain/verilator && make verilator
#   cd rtl/ara/ara/hardware && make checkout && make apply-patches
#
# Run a program (ELF linked for Ara, see programs/runtime/ara):
#   rtl/ara/build/2_lanes/Vara_tb_verilator -l ram,<elf>,elf +itrace=<trace.txt>

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ARA="${ROOT}/rtl/ara/ara"
HW="${ARA}/hardware"
CONFIG=2_lanes
JOBS="$(nproc)"
TRACE=0

while [[ $# -gt 0 ]]; do
    case "$1" in
        --config) CONFIG="$2"; shift 2 ;;
        --jobs)   JOBS="$2"; shift 2 ;;
        --trace)  TRACE=1; shift ;;
        -h|--help) sed -n '2,24p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "unknown option $1" >&2; exit 1 ;;
    esac
done

CONFIG_MK="${ARA}/config/${CONFIG}.mk"
[[ -f "${CONFIG_MK}" ]] || { echo "no Ara config ${CONFIG_MK}" >&2; exit 1; }
NR_LANES="$(sed -n 's/^nr_lanes *?= *//p' "${CONFIG_MK}")"
VLEN="$(sed -n 's/^vlen *?= *//p' "${CONFIG_MK}")"
VERILATOR="${ARA}/install/verilator/bin/verilator"
BENDER="${HW}/bender"
for f in "${VERILATOR}" "${BENDER}"; do
    [[ -x "$f" ]] || { echo "missing $f (see one-time setup in $0)" >&2; exit 1; }
done
[[ -d "${HW}/deps/cva6" ]] || { echo "missing bender deps (see one-time setup in $0)" >&2; exit 1; }

OUT="${ROOT}/rtl/ara/build/${CONFIG}"
rm -rf "${OUT}"; mkdir -p "${OUT}"
echo "Ara ${CONFIG}: NrLanes=${NR_LANES} VLEN=${VLEN} -> ${OUT}"

# File list from bender (same targets/defines as Ara's Makefile), with Ara's
# Verilator top replaced by ours.
cd "${HW}"
"${BENDER}" script flist-plus \
    -t rtl -t cv64a6_imafdcv_sv39 -t tech_cells_generic_include_tc_sram \
    -t tech_cells_generic_include_tc_clk -t exclude_first_pass_decoder \
    -t ara_test -t cva6_test -t verilator -t tech_cells_generic_exclude_deprecated \
    --define NR_LANES="${NR_LANES}" --define VLEN="${VLEN}" \
    --define ARIANE_ACCELERATOR_PORT=1 --define COMMON_CELLS_ASSERTS_OFF \
    | sed "s|^.*/tb/ara_tb_verilator.sv$|${ROOT}/rtl/ara/tb/ara_tb_verilator.sv|" \
    > "${OUT}/flist"
grep -q "rtl/ara/tb/ara_tb_verilator.sv" "${OUT}/flist" \
    || { echo "could not replace ara_tb_verilator.sv in the file list" >&2; exit 1; }

TB="${HW}/tb/verilator"
"${VERILATOR}" -f "${OUT}/flist" \
    -GNrLanes="${NR_LANES}" -GVLEN="${VLEN}" \
    -O3 -Wno-fatal \
    -Wno-PINCONNECTEMPTY -Wno-BLKANDNBLK -Wno-CASEINCOMPLETE -Wno-CMPCONST \
    -Wno-LATCH -Wno-LITENDIAN -Wno-UNOPTFLAT -Wno-UNPACKED -Wno-UNSIGNED \
    -Wno-WIDTH -Wno-WIDTHCONCAT -Wno-ENUMVALUE -Wno-COMBDLY \
    "${TB}/waiver.vlt" \
    --Mdir "${OUT}" -I"${HW}/tb/dpi" \
    --compiler clang \
    -CFLAGS "-DTOPLEVEL_NAME=ara_tb_verilator" -CFLAGS "-DNR_LANES=${NR_LANES}" \
    -CFLAGS "-I${TB}/lowrisc_dv_verilator_memutil_dpi/cpp" \
    -CFLAGS "-I${TB}/lowrisc_dv_verilator_memutil_verilator/cpp" \
    -CFLAGS "-I${TB}/lowrisc_dv_verilator_simutil_verilator/cpp" \
    -LDFLAGS "-lelf" \
    --exe \
    "${TB}"/lowrisc_dv_verilator_memutil_dpi/cpp/*.cc \
    "${TB}"/lowrisc_dv_verilator_memutil_verilator/cpp/*.cc \
    "${TB}"/lowrisc_dv_verilator_simutil_verilator/cpp/*.cc \
    "${TB}/ara_tb.cpp" \
    --cc $([[ ${TRACE} -eq 1 ]] && echo "--trace-fst -Wno-INSECURE") \
    --top-module ara_tb_verilator \
    > "${OUT}/verilate.log" 2>&1 \
    || { grep -m20 -E "%Error" "${OUT}/verilate.log"; exit 1; }

cd "${OUT}"
OBJCACHE='' make -j"${JOBS}" -f Vara_tb_verilator.mk > build.log 2>&1 \
    || { grep -m20 -E "error" build.log; exit 1; }
echo "Built ${OUT}/Vara_tb_verilator"
