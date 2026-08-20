if(NOT DEFINED OBJDUMP OR NOT DEFINED INPUT OR NOT DEFINED OUTPUT)
    message(FATAL_ERROR "OBJDUMP, INPUT and OUTPUT are required")
endif()

execute_process(
    COMMAND "${OBJDUMP}" --source "${INPUT}"
    OUTPUT_FILE "${OUTPUT}"
    RESULT_VARIABLE _result
)

if(NOT _result EQUAL 0)
    message(FATAL_ERROR "objdump failed with exit code ${_result}")
endif()
