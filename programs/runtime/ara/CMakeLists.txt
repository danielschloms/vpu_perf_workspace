# Runtime for Ara (CVA6 + Ara, rtl/ara): Ara's own crt0 and linker script.
#  - crt0.S: sets sp from the DRAM end register, enables F/V, enters main in
#    M-mode via mret; main's return value is written to the EOC register
#    (0xD0000000), which ends the Verilator simulation with that exit code.
#  - init.c: rvtest_init() hook, clears .bss (crt0.S does not).
#  - link.ld: arch.link.ld with sections aligned to max(AXI width (4 * lanes bytes), 64 B).
cmake_minimum_required(VERSION 3.10)
project(bsp_Ara C ASM)

set(ARA_ROOT "${CMAKE_CURRENT_SOURCE_DIR}/../../../rtl/ara/ara" CACHE PATH "Ara checkout")
set(ARA_NR_LANES "2" CACHE STRING "Ara lanes (section alignment of the linker script)")
set(ARA_COMMON "${ARA_ROOT}/apps/common")

math(EXPR ARA_ALIGNMENT "4 * ${ARA_NR_LANES}")
# At least 64 B: CVA6's D$ has 32 B lines (I$ 16 B). The ETISS ELF links its sections on such
# boundaries, so the caches see the same line phase on both sides (matmult-int: ResultArray at
# 16 mod 32 made the scalar D$ misses fall into different loop iterations than in ETISS).
if(ARA_ALIGNMENT LESS 64)
    set(ARA_ALIGNMENT 64)
endif()
file(READ "${ARA_COMMON}/arch.link.ld" _ld)
string(REPLACE "ALIGNMENT" "${ARA_ALIGNMENT}" _ld "${_ld}")
file(WRITE "${CMAKE_CURRENT_BINARY_DIR}/link.ld" "${_ld}")
set(ARA_LINKER "${CMAKE_CURRENT_BINARY_DIR}/link.ld" CACHE INTERNAL "Ara linker script")

add_library(${PROJECT_NAME} STATIC "${ARA_COMMON}/crt0.S" init.c)
target_include_directories(${PROJECT_NAME} PRIVATE "${ARA_COMMON}")
# crt0 references rvtest_init only weakly, which does not pull init.o out of the
# archive: force it for every program linking bsp_Ara.
target_link_options(${PROJECT_NAME} INTERFACE "-Wl,-u,rvtest_init")
