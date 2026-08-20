set(CMAKE_SYSTEM_NAME Generic)
set(CMAKE_SYSTEM_PROCESSOR arm)
set(CMAKE_TRY_COMPILE_TARGET_TYPE STATIC_LIBRARY)

# Propagate the custom toolchain path into CMake's internal try_compile projects.
set(CMAKE_TRY_COMPILE_PLATFORM_VARIABLES ARM_TOOLCHAIN)

set(ARM_TOOLCHAIN "/usr/bin" CACHE PATH "Directory containing arm-none-eabi toolchain binaries")

set(_ARM_NONE_EABI_PREFIX "${ARM_TOOLCHAIN}/arm-none-eabi")

set(CMAKE_C_COMPILER "${_ARM_NONE_EABI_PREFIX}-gcc" CACHE FILEPATH "" FORCE)
set(CMAKE_CXX_COMPILER "${_ARM_NONE_EABI_PREFIX}-g++" CACHE FILEPATH "" FORCE)
set(CMAKE_ASM_COMPILER "${_ARM_NONE_EABI_PREFIX}-gcc" CACHE FILEPATH "" FORCE)
set(CMAKE_OBJCOPY "${_ARM_NONE_EABI_PREFIX}-objcopy" CACHE FILEPATH "" FORCE)
set(CMAKE_OBJDUMP "${_ARM_NONE_EABI_PREFIX}-objdump" CACHE FILEPATH "" FORCE)
set(CMAKE_SIZE "${_ARM_NONE_EABI_PREFIX}-size" CACHE FILEPATH "" FORCE)

if(NOT EXISTS "${CMAKE_C_COMPILER}")
    message(FATAL_ERROR
        "arm-none-eabi-gcc was not found at ${CMAKE_C_COMPILER}. "
        "Set -DARM_TOOLCHAIN=/path/to/toolchain/bin when configuring CMake.")
endif()
