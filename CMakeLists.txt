cmake_minimum_required(VERSION 3.18)

project(py32f0-template LANGUAGES C CXX ASM)

set(PROJECT_NAME_FW "app" CACHE STRING "Firmware output name")
set(MCU_TYPE "PY32F002Bx5" CACHE STRING "Target MCU type")
set(USE_LL_LIB "n" CACHE STRING "Use LL library instead of HAL (y/n or ON/OFF)")
set(ENABLE_PRINTF_FLOAT "n" CACHE STRING "Enable printf floating-point support (y/n or ON/OFF)")
set(USE_FREERTOS "n" CACHE STRING "Build with FreeRTOS (y/n or ON/OFF)")
set(USE_DSP "n" CACHE STRING "Build with CMSIS DSP (y/n or ON/OFF)")
set(USE_EPAPER "n" CACHE STRING "Build with Waveshare e-paper library (y/n or ON/OFF)")
set(FLASH_PROGRM "pyocd" CACHE STRING "Programmer: jlink or pyocd")
set(JLINKEXE "/opt/SEGGER/JLink/JLinkExe" CACHE FILEPATH "Path to JLinkExe")
set(PYOCD_EXE "pyocd" CACHE STRING "Path or command name for PyOCD")

function(normalize_bool var out_var)
    string(TOLOWER "${${var}}" _value)
    if(_value STREQUAL "y" OR _value STREQUAL "yes" OR _value STREQUAL "on" OR _value STREQUAL "true" OR _value STREQUAL "1")
        set(${out_var} TRUE PARENT_SCOPE)
    elseif(_value STREQUAL "n" OR _value STREQUAL "no" OR _value STREQUAL "off" OR _value STREQUAL "false" OR _value STREQUAL "0" OR _value STREQUAL "")
        set(${out_var} FALSE PARENT_SCOPE)
    else()
        message(FATAL_ERROR "${var} must be y/n, yes/no, ON/OFF, true/false, or 1/0; got '${${var}}'")
    endif()
endfunction()

normalize_bool(USE_LL_LIB USE_LL_LIB_BOOL)
normalize_bool(ENABLE_PRINTF_FLOAT ENABLE_PRINTF_FLOAT_BOOL)
normalize_bool(USE_FREERTOS USE_FREERTOS_BOOL)
normalize_bool(USE_DSP USE_DSP_BOOL)
normalize_bool(USE_EPAPER USE_EPAPER_BOOL)

set(SUPPORTED_MCUS
    PY32F002Ax5
    PY32F002Bx5
    PY32F003x4
    PY32F003x6
    PY32F003x8
    PY32F030x6
    PY32F030x8
    PY32F072xB
)
list(FIND SUPPORTED_MCUS "${MCU_TYPE}" _mcu_index)
if(_mcu_index EQUAL -1)
    message(FATAL_ERROR "Unsupported MCU_TYPE='${MCU_TYPE}'. Supported values: ${SUPPORTED_MCUS}")
endif()

if(MCU_TYPE MATCHES "^PY32F07" AND USE_LL_LIB_BOOL)
    message(FATAL_ERROR "LL for PY32F07x is not supported yet")
endif()

string(TOLOWER "${MCU_TYPE}" MCU_TYPE_LOWER)
string(TOUPPER "${MCU_TYPE}" MCU_TYPE_UPPER)

set(FW_SOURCES)
set(FW_INCLUDE_DIRS
    ${CMAKE_CURRENT_SOURCE_DIR}/Libraries/CMSIS/Core/Include
    ${CMAKE_CURRENT_SOURCE_DIR}/Libraries/CMSIS/Device/PY32F0xx/Include
    ${CMAKE_CURRENT_SOURCE_DIR}/User
)
set(FW_DEFINES "${MCU_TYPE}")

file(GLOB USER_C_SOURCES CONFIGURE_DEPENDS ${CMAKE_CURRENT_SOURCE_DIR}/User/*.c)
file(GLOB USER_CPP_SOURCES CONFIGURE_DEPENDS ${CMAKE_CURRENT_SOURCE_DIR}/User/*.cpp)
file(GLOB USER_ASM_SOURCES CONFIGURE_DEPENDS ${CMAKE_CURRENT_SOURCE_DIR}/User/*.s)
list(APPEND FW_SOURCES ${USER_C_SOURCES} ${USER_CPP_SOURCES} ${USER_ASM_SOURCES})

function(add_source_dir dir)
    file(GLOB _c CONFIGURE_DEPENDS "${CMAKE_CURRENT_SOURCE_DIR}/${dir}/*.c")
    file(GLOB _cpp CONFIGURE_DEPENDS "${CMAKE_CURRENT_SOURCE_DIR}/${dir}/*.cpp")
    set(FW_SOURCES ${FW_SOURCES} ${_c} ${_cpp} PARENT_SCOPE)
endfunction()

if(MCU_TYPE MATCHES "^PY32F002B")
    list(APPEND FW_SOURCES
        ${CMAKE_CURRENT_SOURCE_DIR}/Libraries/CMSIS/Device/PY32F0xx/Source/system_py32f002b.c
        ${CMAKE_CURRENT_SOURCE_DIR}/Libraries/CMSIS/Device/PY32F0xx/Source/gcc/startup_py32f002b.s
    )
    if(USE_LL_LIB_BOOL)
        add_source_dir(Libraries/PY32F002B_LL_Driver/Src)
        add_source_dir(Libraries/PY32F002B_LL_BSP/Src)
        list(APPEND FW_INCLUDE_DIRS
            ${CMAKE_CURRENT_SOURCE_DIR}/Libraries/PY32F002B_LL_Driver/Inc
            ${CMAKE_CURRENT_SOURCE_DIR}/Libraries/PY32F002B_LL_BSP/Inc
        )
        list(APPEND FW_DEFINES USE_FULL_LL_DRIVER)
    else()
        add_source_dir(Libraries/PY32F002B_HAL_Driver/Src)
        add_source_dir(Libraries/PY32F002B_HAL_BSP/Src)
        list(APPEND FW_INCLUDE_DIRS
            ${CMAKE_CURRENT_SOURCE_DIR}/Libraries/PY32F002B_HAL_Driver/Inc
            ${CMAKE_CURRENT_SOURCE_DIR}/Libraries/PY32F002B_HAL_BSP/Inc
        )
    endif()
elseif(MCU_TYPE MATCHES "^PY32F07")
    list(APPEND FW_SOURCES
        ${CMAKE_CURRENT_SOURCE_DIR}/Libraries/CMSIS/Device/PY32F0xx/Source/system_py32f07x.c
        ${CMAKE_CURRENT_SOURCE_DIR}/Libraries/CMSIS/Device/PY32F0xx/Source/gcc/startup_py32f072.s
    )
    add_source_dir(Libraries/PY32F07x_HAL_Driver/Src)
    add_source_dir(Libraries/PY32F07x_HAL_BSP/Src)
    list(APPEND FW_INCLUDE_DIRS
        ${CMAKE_CURRENT_SOURCE_DIR}/Libraries/PY32F07x_HAL_Driver/Inc
        ${CMAKE_CURRENT_SOURCE_DIR}/Libraries/PY32F07x_HAL_BSP/Inc
    )
    list(APPEND FW_DEFINES USE_HAL_DRIVER)
else()
    list(APPEND FW_SOURCES ${CMAKE_CURRENT_SOURCE_DIR}/Libraries/CMSIS/Device/PY32F0xx/Source/system_py32f0xx.c)
    if(MCU_TYPE MATCHES "^PY32F002A")
        list(APPEND FW_SOURCES ${CMAKE_CURRENT_SOURCE_DIR}/Libraries/CMSIS/Device/PY32F0xx/Source/gcc/startup_py32f002a.s)
    elseif(MCU_TYPE MATCHES "^PY32F003")
        list(APPEND FW_SOURCES ${CMAKE_CURRENT_SOURCE_DIR}/Libraries/CMSIS/Device/PY32F0xx/Source/gcc/startup_py32f003.s)
    elseif(MCU_TYPE MATCHES "^PY32F030")
        list(APPEND FW_SOURCES ${CMAKE_CURRENT_SOURCE_DIR}/Libraries/CMSIS/Device/PY32F0xx/Source/gcc/startup_py32f030.s)
    endif()

    if(USE_LL_LIB_BOOL)
        add_source_dir(Libraries/PY32F0xx_LL_Driver/Src)
        add_source_dir(Libraries/PY32F0xx_LL_BSP/Src)
        list(APPEND FW_INCLUDE_DIRS
            ${CMAKE_CURRENT_SOURCE_DIR}/Libraries/PY32F0xx_LL_Driver/Inc
            ${CMAKE_CURRENT_SOURCE_DIR}/Libraries/PY32F0xx_LL_BSP/Inc
        )
        list(APPEND FW_DEFINES USE_FULL_LL_DRIVER)
    else()
        add_source_dir(Libraries/PY32F0xx_HAL_Driver/Src)
        add_source_dir(Libraries/PY32F0xx_HAL_BSP/Src)
        list(APPEND FW_INCLUDE_DIRS
            ${CMAKE_CURRENT_SOURCE_DIR}/Libraries/PY32F0xx_HAL_Driver/Inc
            ${CMAKE_CURRENT_SOURCE_DIR}/Libraries/PY32F0xx_HAL_BSP/Inc
        )
    endif()
endif()

if(USE_FREERTOS_BOOL)
    add_source_dir(Libraries/FreeRTOS)
    add_source_dir(Libraries/FreeRTOS/portable/GCC/ARM_CM0)
    list(APPEND FW_SOURCES ${CMAKE_CURRENT_SOURCE_DIR}/Libraries/FreeRTOS/portable/MemMang/heap_4.c)
    list(APPEND FW_INCLUDE_DIRS
        ${CMAKE_CURRENT_SOURCE_DIR}/Libraries/FreeRTOS/include
        ${CMAKE_CURRENT_SOURCE_DIR}/Libraries/FreeRTOS/portable/GCC/ARM_CM0
    )
endif()

if(USE_DSP_BOOL)
    foreach(_dir
        BasicMathFunctions BayesFunctions CommonTables ComplexMathFunctions ControllerFunctions
        DistanceFunctions FastMathFunctions FilteringFunctions InterpolationFunctions MatrixFunctions
        QuaternionMathFunctions StatisticsFunctions SupportFunctions SVMFunctions TransformFunctions
    )
        list(APPEND FW_SOURCES ${CMAKE_CURRENT_SOURCE_DIR}/Libraries/CMSIS/DSP/Source/${_dir}/${_dir}.c)
    endforeach()
    list(APPEND FW_INCLUDE_DIRS
        ${CMAKE_CURRENT_SOURCE_DIR}/Libraries/CMSIS/DSP/Include
        ${CMAKE_CURRENT_SOURCE_DIR}/Libraries/CMSIS/DSP/PrivateInclude
    )
endif()

if(USE_EPAPER_BOOL)
    foreach(_dir Lib Examples Fonts GUI)
        add_source_dir(Libraries/EPaper/${_dir})
        list(APPEND FW_INCLUDE_DIRS ${CMAKE_CURRENT_SOURCE_DIR}/Libraries/EPaper/${_dir})
    endforeach()
endif()

set(LINKER_SCRIPT ${CMAKE_CURRENT_SOURCE_DIR}/Libraries/LDScripts/${MCU_TYPE_LOWER}.ld)
if(NOT EXISTS "${LINKER_SCRIPT}")
    message(FATAL_ERROR "Linker script not found: ${LINKER_SCRIPT}")
endif()

add_executable(${PROJECT_NAME_FW} ${FW_SOURCES})
set_target_properties(${PROJECT_NAME_FW} PROPERTIES
    OUTPUT_NAME ${PROJECT_NAME_FW}
    SUFFIX ".elf"
    RUNTIME_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}
)

target_include_directories(${PROJECT_NAME_FW} PRIVATE ${FW_INCLUDE_DIRS})
target_compile_definitions(${PROJECT_NAME_FW} PRIVATE ${FW_DEFINES})
target_compile_options(${PROJECT_NAME_FW} PRIVATE
    -mcpu=cortex-m0plus
    -gdwarf-3
    -Os
    -Wall
    -ffunction-sections
    -fdata-sections
    $<$<COMPILE_LANGUAGE:C>:-std=c17>
    $<$<COMPILE_LANGUAGE:CXX>:-std=c++11>
    $<$<COMPILE_LANGUAGE:ASM>:-Wa,--warn>
)

target_link_options(${PROJECT_NAME_FW} PRIVATE
    -mcpu=cortex-m0plus
    -specs=nano.specs
    -specs=nosys.specs
    -lc
    -lm
    -T${LINKER_SCRIPT}
    -Wl,-Map=${CMAKE_BINARY_DIR}/${PROJECT_NAME_FW}.map
    -Wl,--gc-sections
    -Wl,--print-memory-usage
)

if(CMAKE_C_COMPILER_VERSION VERSION_GREATER_EQUAL 12)
    target_link_options(${PROJECT_NAME_FW} PRIVATE -Wl,--no-warn-rwx-segments)
endif()
if(ENABLE_PRINTF_FLOAT_BOOL)
    target_link_options(${PROJECT_NAME_FW} PRIVATE -u _printf_float)
endif()

add_custom_command(TARGET ${PROJECT_NAME_FW} POST_BUILD
    COMMAND ${CMAKE_OBJCOPY} -I elf32-littlearm -O binary $<TARGET_FILE:${PROJECT_NAME_FW}> ${CMAKE_BINARY_DIR}/${PROJECT_NAME_FW}.bin
    COMMAND ${CMAKE_OBJCOPY} -I elf32-littlearm -O ihex $<TARGET_FILE:${PROJECT_NAME_FW}> ${CMAKE_BINARY_DIR}/${PROJECT_NAME_FW}.hex
    COMMAND ${CMAKE_COMMAND}
        -DOBJDUMP=${CMAKE_OBJDUMP}
        -DINPUT=$<TARGET_FILE:${PROJECT_NAME_FW}>
        -DOUTPUT=${CMAKE_BINARY_DIR}/${PROJECT_NAME_FW}.lst
        -P ${CMAKE_CURRENT_SOURCE_DIR}/cmake/objdump.cmake
    COMMAND ${CMAKE_SIZE} $<TARGET_FILE:${PROJECT_NAME_FW}>
    COMMENT "Generating ${PROJECT_NAME_FW}.bin, ${PROJECT_NAME_FW}.hex and ${PROJECT_NAME_FW}.lst"
)

if(FLASH_PROGRM STREQUAL "jlink")
    add_custom_target(flash
        DEPENDS ${PROJECT_NAME_FW}
        COMMAND ${JLINKEXE}
            -device ${MCU_TYPE_UPPER}
            -if swd
            -speed 4000
            -JLinkScriptFile ${CMAKE_CURRENT_SOURCE_DIR}/Misc/jlink-script
            -CommanderScript ${CMAKE_CURRENT_SOURCE_DIR}/Misc/jlink-command
        USES_TERMINAL
    )
elseif(FLASH_PROGRM STREQUAL "pyocd")
    add_custom_target(flash
        DEPENDS ${PROJECT_NAME_FW}
        COMMAND ${PYOCD_EXE} erase -t ${MCU_TYPE_LOWER} --chip --config ${CMAKE_CURRENT_SOURCE_DIR}/Misc/pyocd.yaml
        COMMAND ${PYOCD_EXE} load $<TARGET_FILE:${PROJECT_NAME_FW}> -t ${MCU_TYPE_LOWER} --config ${CMAKE_CURRENT_SOURCE_DIR}/Misc/pyocd.yaml
        USES_TERMINAL
    )
else()
    message(FATAL_ERROR "FLASH_PROGRM must be 'jlink' or 'pyocd'; got '${FLASH_PROGRM}'")
endif()

message(STATUS "MCU_TYPE=${MCU_TYPE}")
message(STATUS "USE_LL_LIB=${USE_LL_LIB}")
message(STATUS "ENABLE_PRINTF_FLOAT=${ENABLE_PRINTF_FLOAT}")
message(STATUS "USE_FREERTOS=${USE_FREERTOS}")
message(STATUS "USE_DSP=${USE_DSP}")
message(STATUS "USE_EPAPER=${USE_EPAPER}")
message(STATUS "FLASH_PROGRM=${FLASH_PROGRM}")
