cmake_minimum_required(VERSION 3.10)
project(tesla_memc_contract LANGUAGES CXX)
add_library(tesla_memc_contract SHARED src/memc_backend_contract.cpp)
target_include_directories(tesla_memc_contract PUBLIC ${CMAKE_CURRENT_SOURCE_DIR}/include)
target_compile_features(tesla_memc_contract PUBLIC cxx_std_11)
set_target_properties(tesla_memc_contract PROPERTIES CXX_VISIBILITY_PRESET hidden)

# CPU reference is an isolated experiment, not enabled in the TV display path.
add_library(tesla_memc_cpu_reference STATIC src/memc_cpu_reference.cpp)
target_compile_features(tesla_memc_cpu_reference PUBLIC cxx_std_11)
