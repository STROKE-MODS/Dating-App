# Additional clean files
cmake_minimum_required(VERSION 3.16)

if("${CONFIG}" STREQUAL "" OR "${CONFIG}" STREQUAL "Debug")
  file(REMOVE_RECURSE
  "CMakeFiles\\smart_match_autogen.dir\\AutogenUsed.txt"
  "CMakeFiles\\smart_match_autogen.dir\\ParseCache.txt"
  "smart_match_autogen"
  )
endif()
