cmake_minimum_required(VERSION 3.14)
project(essense_llama C CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_POSITION_INDEPENDENT_CODE ON)

# Where to take llama.cpp from. Point LLAMA_CPP_SOURCE_DIR at an existing
# checkout to skip the download, or override LLAMA_CPP_GIT_TAG to pin a
# release tag (e.g. a bXXXX tag) for reproducible builds.
set(LLAMA_CPP_SOURCE_DIR "" CACHE PATH "Existing llama.cpp checkout to build against")
set(LLAMA_CPP_GIT_TAG "master" CACHE STRING "llama.cpp git tag/branch to fetch")

set(LLAMA_BUILD_TESTS OFF CACHE BOOL "" FORCE)
set(LLAMA_BUILD_EXAMPLES OFF CACHE BOOL "" FORCE)
set(LLAMA_BUILD_TOOLS OFF CACHE BOOL "" FORCE)
set(LLAMA_BUILD_SERVER OFF CACHE BOOL "" FORCE)
set(LLAMA_CURL OFF CACHE BOOL "" FORCE)

if(LLAMA_CPP_SOURCE_DIR)
  add_subdirectory(${LLAMA_CPP_SOURCE_DIR} ${CMAKE_BINARY_DIR}/llama.cpp)
else()
  include(FetchContent)
  FetchContent_Declare(
    llama_cpp
    GIT_REPOSITORY https://github.com/ggml-org/llama.cpp
    GIT_TAG ${LLAMA_CPP_GIT_TAG}
    GIT_SHALLOW TRUE
  )
  FetchContent_MakeAvailable(llama_cpp)
endif()

add_library(essense_llama SHARED src/essense_llama.cpp)
target_include_directories(essense_llama PUBLIC include)
target_compile_definitions(essense_llama PRIVATE ESSENSE_LLAMA_BUILD)
target_link_libraries(essense_llama PRIVATE llama)
