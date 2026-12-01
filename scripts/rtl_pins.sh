#!/usr/bin/env bash
#
# Pin the exact RTL version (Vicuna2 + scalar cores + nested submodules) used
# to build the Verilator model.
#
# The pins live in rtl/rtl-pins.lock, one repository per line:
#   <path relative to repo root>  <commit>  <origin url>
# Parents are listed before their nested submodules. Only repositories that
# the RTL build needs (i.e. that were initialised when pinning) are listed.
#
# Usage:
#   scripts/rtl_pins.sh check              verify every repo is at its pin and clean
#   scripts/rtl_pins.sh checkout [--force] init/fetch and check out the pinned commits
#                                          (--force: also when a repo has local changes)
#   scripts/rtl_pins.sh pin [--force]      write the lock file from the current checkouts
#                                          (--force: also when a repo has local changes)
#
# After `checkout`, rebuild the model with scripts/build_verilator.sh.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOCK="${ROOT}/rtl/rtl-pins.lock"
RTL_SUBMODULE_ROOT="rtl/vicuna2/rtl"

usage() { sed -n '2,20p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit "${1:-0}"; }

is_dirty() { [[ -n "$(git -C "${ROOT}/$1" status --porcelain --ignore-submodules=all)" ]]; }

# All initialised repositories below the RTL submodule root, parents first.
list_repos() {
    git -C "${ROOT}" submodule --quiet foreach --recursive \
        'echo "$displaypath"' | grep "^${RTL_SUBMODULE_ROOT}/" || true
}

cmd_pin() {
    local force=$1 dirty=0 tmp
    tmp="$(mktemp)"
    {
        echo "# RTL pins, written by scripts/rtl_pins.sh pin on $(date +%F)."
        echo "# path  commit  origin"
    } > "${tmp}"
    while read -r path; do
        if is_dirty "${path}"; then
            echo "DIRTY: ${path}" >&2
            dirty=1
        fi
        printf '%s %s %s\n' "${path}" "$(git -C "${ROOT}/${path}" rev-parse HEAD)" \
            "$(git -C "${ROOT}/${path}" remote get-url origin 2>/dev/null || echo -)" >> "${tmp}"
    done < <(list_repos)
    if [[ ${dirty} -eq 1 && ${force} -eq 0 ]]; then
        rm -f "${tmp}"
        echo "Refusing to pin repositories with local changes (use --force)." >&2
        exit 1
    fi
    mv "${tmp}" "${LOCK}"
    echo "Wrote ${LOCK#${ROOT}/} ($(grep -vc '^#' "${LOCK}") repositories)."
    echo "To record the top-level pins in git as well: git add ${RTL_SUBMODULE_ROOT}/*"
}

# Iterate over the lock file: calls "$1 <path> <commit> <url>" per entry.
for_each_pin() {
    [[ -f "${LOCK}" ]] || { echo "No lock file ${LOCK}; run 'pin' first." >&2; exit 1; }
    local path commit url
    while read -r path commit url; do
        [[ -z "${path}" || "${path}" == \#* ]] && continue
        "$1" "${path}" "${commit}" "${url}"
    done < "${LOCK}"
}

CHECK_FAILED=0
check_one() {
    local path=$1 commit=$2 head
    if ! head="$(git -C "${ROOT}/${path}" rev-parse HEAD 2>/dev/null)"; then
        echo "MISSING  ${path}"
        CHECK_FAILED=1
    elif [[ "${head}" != "${commit}" ]]; then
        echo "MISMATCH ${path}: at ${head:0:10}, pinned ${commit:0:10}"
        CHECK_FAILED=1
    elif is_dirty "${path}"; then
        echo "DIRTY    ${path} (at pinned ${commit:0:10})"
        CHECK_FAILED=1
    else
        echo "ok       ${path} ${commit:0:10}"
    fi
}

FORCE=0
checkout_one() {
    local path=$1 commit=$2 parent rel
    parent="$(dirname "${path}")"
    # Find the repository that contains this submodule.
    while [[ "${parent}" != "." ]] && ! git -C "${ROOT}/${parent}" rev-parse --show-toplevel \
            2>/dev/null | grep -qx "${ROOT}/${parent}"; do
        parent="$(dirname "${parent}")"
    done
    [[ "${parent}" == "." ]] && parent_dir="${ROOT}" || parent_dir="${ROOT}/${parent}"
    rel="${ROOT}/${path}"; rel="${rel#${parent_dir}/}"

    if ! git -C "${ROOT}/${path}" rev-parse HEAD > /dev/null 2>&1 \
            || [[ "$(git -C "${ROOT}/${path}" rev-parse --show-toplevel)" != "${ROOT}/${path}" ]]; then
        echo "init     ${path}"
        git -C "${parent_dir}" submodule update --init -- "${rel}"
    fi
    if is_dirty "${path}" && [[ ${FORCE} -eq 0 ]]; then
        echo "DIRTY    ${path}: refusing to check out (use --force)" >&2
        exit 1
    fi
    if ! git -C "${ROOT}/${path}" cat-file -e "${commit}^{commit}" 2>/dev/null; then
        echo "fetch    ${path}"
        git -C "${ROOT}/${path}" fetch --quiet origin "${commit}" \
            || git -C "${ROOT}/${path}" fetch --quiet origin
    fi
    if [[ "$(git -C "${ROOT}/${path}" rev-parse HEAD)" != "${commit}" ]]; then
        echo "checkout ${path} ${commit:0:10}"
        git -C "${ROOT}/${path}" checkout --quiet --detach "${commit}"
    else
        echo "ok       ${path} ${commit:0:10}"
    fi
}

case "${1:-}" in
    pin)
        cmd_pin "$([[ "${2:-}" == --force ]] && echo 1 || echo 0)" ;;
    check)
        for_each_pin check_one
        exit ${CHECK_FAILED} ;;
    checkout)
        [[ "${2:-}" == --force ]] && FORCE=1
        for_each_pin checkout_one
        echo "Done. Rebuild the model: scripts/build_verilator.sh" ;;
    -h|--help) usage 0 ;;
    *) usage 1 ;;
esac
