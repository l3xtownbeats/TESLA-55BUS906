cmake_minimum_required(VERSION 3.16)
project(tesla_system_memc LANGUAGES C CXX)

set(CMAKE_C_STANDARD 11)
set(CMAKE_C_STANDARD_REQUIRED ON)
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

add_library(tesla_memc_hw_backend STATIC src/memc_hw_backend.cpp)
target_include_directories(tesla_memc_hw_backend PUBLIC ${CMAKE_CURRENT_SOURCE_DIR}/include)
target_compile_options(tesla_memc_hw_backend PRIVATE -Wall -Wextra -Werror)

include(CTest)
if(BUILD_TESTING)
    add_executable(memc_hw_backend_test tests/memc_hw_backend_test.cpp)
    target_link_libraries(memc_hw_backend_test PRIVATE tesla_memc_hw_backend)
    add_test(NAME memc_hw_backend_test COMMAND memc_hw_backend_test)

    add_executable(memc_hw_provider_test tests/memc_hw_provider_test.cpp)
    target_link_libraries(memc_hw_provider_test PRIVATE tesla_memc_hw_backend)
    add_test(NAME memc_hw_provider_test COMMAND memc_hw_provider_test)
endif()
