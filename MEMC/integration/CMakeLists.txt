cmake_minimum_required(VERSION 3.10)
project(tesla_memc_contract LANGUAGES CXX)
add_library(tesla_memc_contract SHARED src/memc_backend_contract.cpp)
target_include_directories(tesla_memc_contract PUBLIC ${CMAKE_CURRENT_SOURCE_DIR}/include)
target_compile_features(tesla_memc_contract PUBLIC cxx_std_11)

# CPU reference is an isolated experiment, not enabled in the TV display path.
add_library(tesla_memc_cpu_reference STATIC src/memc_cpu_reference.cpp)
target_compile_features(tesla_memc_cpu_reference PUBLIC cxx_std_11)

include(CTest)
if(BUILD_TESTING)
    add_executable(memc_cpu_reference_test tests/memc_cpu_reference_test.cpp)
    target_link_libraries(memc_cpu_reference_test PRIVATE tesla_memc_cpu_reference)
    target_include_directories(memc_cpu_reference_test PRIVATE ${CMAKE_CURRENT_SOURCE_DIR}/include)
    add_test(NAME memc_cpu_reference_test COMMAND memc_cpu_reference_test)
endif()
