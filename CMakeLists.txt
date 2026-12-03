cmake_minimum_required(VERSION 3.20)
project(LocoRoco1PortableKit VERSION 0.1.0 LANGUAGES CXX)

# Pinned PortableKit checkout; apply patches/portablekit-compat.patch before building.
# Override with -DPORTABLEKIT_SOURCE_DIR=... if needed.
set(PORTABLEKIT_SOURCE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/PortableKit" CACHE PATH "Path to PortableKit checkout")
if(NOT EXISTS "${PORTABLEKIT_SOURCE_DIR}/CMakeLists.txt")
    message(FATAL_ERROR "PortableKit not found at: ${PORTABLEKIT_SOURCE_DIR}")
endif()
add_subdirectory("${PORTABLEKIT_SOURCE_DIR}" "${CMAKE_CURRENT_BINARY_DIR}/portablekit")

portablekit_add_game(LocoRoco1Native
    PROFILE_DIR "${CMAKE_CURRENT_SOURCE_DIR}"
    SOURCES host/locoroco1_profile.cpp)
# Set the official executable name.
set_target_properties(LocoRoco1Native PROPERTIES
    OUTPUT_NAME "PettonRecomp"
)

# Hide the console window in Windows builds.
option(PETTONRECOMP_SHOW_CONSOLE "Show the debug console" OFF)

if(WIN32)
    if(EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/resources/LocoRoco_Kulche.ico")
        enable_language(RC)
        target_sources(LocoRoco1Native PRIVATE
            "${CMAKE_CURRENT_SOURCE_DIR}/resources/pettonrecomp.rc")
        target_include_directories(LocoRoco1Native PRIVATE
            "${CMAKE_CURRENT_SOURCE_DIR}/resources")
    endif()

    if(MSVC AND NOT PETTONRECOMP_SHOW_CONSOLE)
        set_target_properties(LocoRoco1Native PROPERTIES
            WIN32_EXECUTABLE TRUE)
        target_link_options(LocoRoco1Native PRIVATE
            "/ENTRY:mainCRTStartup")
    endif()
endif()

# Scope release defaults to this executable, not other PortableKit targets.
option(PETTONRECOMP_COMPAT "Enable PettonRecomp compatibility corrections" ON)
if(PETTONRECOMP_COMPAT)
    target_compile_definitions(LocoRoco1Native PRIVATE PETTONRECOMP_COMPAT=1)
endif()
