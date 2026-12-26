# amyx-vintage: out-of-tree amyx DSP plugins (the PicoVintageSynthCollection engines). Builds amyx's
# host side (the amyx-dsp harness, the LV2 bundles, ctest) with plugins/ as an extra plugin dir.
#   cmake -B build && cmake --build build -j && ctest --test-dir build
#   -DAMYX_LV2_ONLY=ON      only the LV2 bundles (see amyx/host/lv2/README.md)
cmake_minimum_required(VERSION 3.16)
project(amyx_vintage C CXX)
set(CMAKE_CXX_STANDARD 17)
enable_testing()

if(NOT EXISTS ${CMAKE_CURRENT_SOURCE_DIR}/amyx/host/CMakeLists.txt)
  message(FATAL_ERROR "amyx/ is empty: git submodule update --init")
endif()
set(AMYX_EXTRA_PLUGIN_DIRS ${CMAKE_CURRENT_SOURCE_DIR}/plugins CACHE STRING "amyx out-of-tree plugin dirs")
# LV2: amyx's default bundle list covers every extra plugin; our bit-exact cases join amyx's ctest
# lv2_bitexact (which also checks every bundle's TTL)
set(AMYX_LV2_BITEXACT_CASES ${CMAKE_CURRENT_SOURCE_DIR}/test/lv2_bitexact.sh CACHE STRING "lv2_bitexact cases")
add_subdirectory(amyx/host amyx)

if(NOT AMYX_LV2_ONLY)
  # the bundles' identity: URI base, "AMYX" name prefix, licence (plugins/plugins.cmake)
  add_test(NAME vintage_ttl COMMAND ${CMAKE_CURRENT_SOURCE_DIR}/test/check_ttl.sh ${CMAKE_BINARY_DIR}/lv2)
endif()
