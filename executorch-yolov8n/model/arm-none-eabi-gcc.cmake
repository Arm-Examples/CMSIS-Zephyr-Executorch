#
# Copyright (c) 2020-2022 Arm Limited. All rights reserved.
#
# SPDX-License-Identifier: Apache-2.0
#
# Licensed under the Apache License, Version 2.0 (the License); you may
# not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
# www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an AS IS BASIS, WITHOUT
# WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#

# Copied this file from core_platform/cmake/toolchain/arm-non-eabi-gcc.cmake And
# modified to align better with cs300 platform

set(TARGET_CPU
    "cortex-m55"
    CACHE STRING "Target CPU"
)
string(TOLOWER ${TARGET_CPU} CMAKE_SYSTEM_PROCESSOR)

set(CMAKE_SYSTEM_NAME Generic)

# Locate the ARM toolchain across ExecuTorch 1.0/1.1/1.2 layouts and host arches.
set(ARM_TOOLCHAIN_HINTS
    "$ENV{EXECUTORCH_ARM_TOOLCHAIN_PATH}"
    "$ENV{ARM_TOOLCHAIN_PATH}"
)

file(GLOB ARM_TOOLCHAIN_GLOB_DIRS
    "/workspace/executorch/examples/arm/arm-gnu-toolchain-*-arm-none-eabi/bin"
    "/workspace/executorch/examples/arm/*/arm-gnu-toolchain-*-arm-none-eabi/bin"
    "/workspace/executorch/examples/arm/*/*/arm-gnu-toolchain-*-arm-none-eabi/bin"
)

list(APPEND ARM_TOOLCHAIN_HINTS ${ARM_TOOLCHAIN_GLOB_DIRS})

find_program(ARM_GCC_EXECUTABLE
    NAMES arm-none-eabi-gcc
    HINTS ${ARM_TOOLCHAIN_HINTS}
)

if(NOT ARM_GCC_EXECUTABLE)
    message(FATAL_ERROR
        "ARM GCC toolchain not found. Set EXECUTORCH_ARM_TOOLCHAIN_PATH to the toolchain bin directory. "
        "Searched ExecuTorch under /workspace/executorch/examples/arm and the current PATH."
    )
endif()

get_filename_component(ARM_TOOLCHAIN_PATH "${ARM_GCC_EXECUTABLE}" DIRECTORY)
set(ARM_GXX_EXECUTABLE "${ARM_TOOLCHAIN_PATH}/arm-none-eabi-g++")
set(ARM_LD_EXECUTABLE "${ARM_TOOLCHAIN_PATH}/arm-none-eabi-ld")
set(ARM_AR_EXECUTABLE "${ARM_TOOLCHAIN_PATH}/arm-none-eabi-ar")
set(ARM_RANLIB_EXECUTABLE "${ARM_TOOLCHAIN_PATH}/arm-none-eabi-ranlib")

if(NOT EXISTS "${ARM_GXX_EXECUTABLE}")
    message(FATAL_ERROR "ARM toolchain is incomplete: missing ${ARM_GXX_EXECUTABLE}")
endif()

message(STATUS "Found ARM toolchain: ${ARM_TOOLCHAIN_PATH}")
set(CMAKE_C_COMPILER "${ARM_GCC_EXECUTABLE}")
set(CMAKE_CXX_COMPILER "${ARM_GXX_EXECUTABLE}")
set(CMAKE_ASM_COMPILER "${ARM_GCC_EXECUTABLE}")
set(CMAKE_LINKER "${ARM_LD_EXECUTABLE}")
if(EXISTS "${ARM_AR_EXECUTABLE}")
    set(CMAKE_AR "${ARM_AR_EXECUTABLE}")
endif()
if(EXISTS "${ARM_RANLIB_EXECUTABLE}")
    set(CMAKE_RANLIB "${ARM_RANLIB_EXECUTABLE}")
endif()

set(CMAKE_EXECUTABLE_SUFFIX ".elf")
set(CMAKE_TRY_COMPILE_TARGET_TYPE STATIC_LIBRARY)
set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)
set(CMAKE_FIND_ROOT_PATH_MODE_LIBRARY ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_INCLUDE ONLY)

# Select C/C++ version
set(CMAKE_C_STANDARD 11)
set(CMAKE_CXX_STANDARD 17)

set(GCC_CPU ${CMAKE_SYSTEM_PROCESSOR})
string(REPLACE "cortex-m85" "cortex-m55" GCC_CPU ${GCC_CPU})

# Zephyr-compatible stdint definitions
# Zephyr redefines __INT32_TYPE__ from 'long int' to 'int' for consistent printf behavior.
# We must use the same definitions to avoid C++ ABI/mangling mismatches.
set(ZEPHYR_STDINT_COMPAT_H "${CMAKE_CURRENT_LIST_DIR}/../src/zephyr_stdint_compat.h")

# Compile options
add_compile_options(
  -mcpu=${GCC_CPU} -mthumb "$<$<CONFIG:DEBUG>:-gdwarf-3>"
  "$<$<COMPILE_LANGUAGE:CXX>:-fno-unwind-tables;-fno-rtti;-fno-exceptions>"
  -fdata-sections -ffunction-sections
  -fno-pic -fno-pie
  -imacros ${ZEPHYR_STDINT_COMPAT_H}
)

# Compile defines
add_compile_definitions("$<$<NOT:$<CONFIG:DEBUG>>:NDEBUG>")

# Link options
add_link_options(-mcpu=${GCC_CPU} -mthumb)

if(SEMIHOSTING)
  add_link_options(--specs=rdimon.specs)
else()
  add_link_options(--specs=nosys.specs)
endif()

# Set floating point unit
if(CMAKE_SYSTEM_PROCESSOR MATCHES "\\+fp")
  set(FLOAT hard)
elseif(CMAKE_SYSTEM_PROCESSOR MATCHES "\\+nofp")
  set(FLOAT soft)
elseif(
  CMAKE_SYSTEM_PROCESSOR MATCHES "cortex-m33(\\+|$)"
  OR CMAKE_SYSTEM_PROCESSOR MATCHES "cortex-m55(\\+|$)"
  OR CMAKE_SYSTEM_PROCESSOR MATCHES "cortex-m85(\\+|$)"
)
  set(FLOAT hard)
elseif(CMAKE_SYSTEM_PROCESSOR MATCHES "cortex-m4(\\+|$)"
       OR CMAKE_SYSTEM_PROCESSOR MATCHES "cortex-m7(\\+|$)"
)
  set(FLOAT hard)
  set(FPU_CONFIG "fpv4-sp-d16")
  add_compile_options(-mfpu=${FPU_CONFIG})
  add_link_options(-mfpu=${FPU_CONFIG})
else()
  set(FLOAT soft)
endif()

if(FLOAT)
  add_compile_options(-mfloat-abi=${FLOAT})
  add_link_options(-mfloat-abi=${FLOAT})
endif()

add_link_options(LINKER:--nmagic,--gc-sections)

# Compilation warnings
add_compile_options(
  # -Wall -Wextra -Wcast-align -Wdouble-promotion -Wformat
  # -Wmissing-field-initializers -Wnull-dereference -Wredundant-decls -Wshadow
  # -Wswitch -Wswitch-default -Wunused -Wno-redundant-decls
  -Wno-error=deprecated-declarations -Wno-error=shift-count-overflow -Wno-psabi
)
