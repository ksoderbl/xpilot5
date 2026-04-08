# CMakeLists.txt
cmake_minimum_required(VERSION 3.20)

project(xpilot5 VERSION 0.1 LANGUAGES C CXX)

set(CMAKE_C_STANDARD 99)
set(CMAKE_C_STANDARD_REQUIRED ON)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

include(GNUInstallDirs)

option(XPILOT5_BUILD_CONTROL "Build FLTK control/editor program" ON)
option(XPILOT5_BUILD_SCORESERVER "Build score server" ON)
option(XPILOT5_BUILD_REPLAY "Build replay tool" OFF)
option(XPILOT5_ENABLE_CLIENT_SOUND "Enable OpenAL client sound if available" ON)
option(XPILOT5_ENABLE_SERVER_SOUND "Enable server sound support" ON)

find_package(X11 REQUIRED)

# FLTK is only needed for the control/editor side.
if(XPILOT5_BUILD_CONTROL)
    find_package(FLTK QUIET)
endif()

# OpenAL is optional for the client.
if(XPILOT5_ENABLE_CLIENT_SOUND)
    find_package(OpenAL QUIET)
endif()

# PNG/ZLIB are often needed by the FLTK image bits.
find_package(PNG QUIET)
find_package(ZLIB QUIET)

set(XPILOT5_SRC_DIR ${CMAKE_SOURCE_DIR}/src)
set(XPILOT5_LIB_DIR ${CMAKE_SOURCE_DIR}/lib)

# Conservative compile defs modeled after the old configure build.
add_compile_definitions(_UNIX)

# Paths used by old code/config.
set(XPILOT5_INSTALL_DATADIR "${CMAKE_INSTALL_FULL_DATADIR}/xpilot5")
set(XPILOT5_INSTALL_BINDIR "${CMAKE_INSTALL_FULL_BINDIR}")

add_compile_definitions(
    VARDIR="${CMAKE_INSTALL_FULL_LOCALSTATEDIR}/xpilot5/"
    LIBDIR="${XPILOT5_INSTALL_DATADIR}/"
    BINDIR="${XPILOT5_INSTALL_BINDIR}/"
)

# -------------------------
# common library
# -------------------------
file(GLOB XP_COMMON_CPP CONFIGURE_DEPENDS
    "${XPILOT5_SRC_DIR}/common/*.cpp"
)

if(UNIX AND NOT APPLE)
    list(REMOVE_ITEM XP_COMMON_CPP
        "${XPILOT5_SRC_DIR}/common/Ini.Win.cpp"
    )
endif()

list(REMOVE_ITEM XP_COMMON_CPP
    "${XPILOT5_SRC_DIR}/common/ServerOptionsNetClientFl.cpp"
    "${XPILOT5_SRC_DIR}/common/ServerOptionsPopup.cpp"
    "${XPILOT5_SRC_DIR}/common/ServerSite.cpp"
)

# version.h is generated in the old build; for now, if there is no generated
# version.h in the source tree, create a tiny one in the build tree.
set(XPILOT5_GENERATED_DIR "${CMAKE_BINARY_DIR}/generated")
file(MAKE_DIRECTORY "${XPILOT5_GENERATED_DIR}")

if(EXISTS "${XPILOT5_SRC_DIR}/common/version.h")
    set(XPILOT5_VERSION_HEADER "${XPILOT5_SRC_DIR}/common/version.h")
else()
    set(XPILOT5_VERSION_HEADER "${XPILOT5_GENERATED_DIR}/version.h")
    file(WRITE "${XPILOT5_VERSION_HEADER}" "#pragma once\n#define XPILOT_VERSION \"xpilot5\"\n")
endif()

add_library(xpcommon STATIC ${XP_COMMON_CPP})

target_include_directories(xpcommon
    PUBLIC
        "${XPILOT5_SRC_DIR}/common"
        "${XPILOT5_SRC_DIR}/serverlib"
        "${XPILOT5_GENERATED_DIR}"
        ${X11_INCLUDE_DIR}
)

target_link_libraries(xpcommon
    PUBLIC
        ${X11_LIBRARIES}
)

# Common subdirectories used by the old build.
if(EXISTS "${XPILOT5_SRC_DIR}/common/expat")
    target_include_directories(xpcommon PUBLIC "${XPILOT5_SRC_DIR}/common/expat")
endif()
if(EXISTS "${XPILOT5_SRC_DIR}/common/web")
    target_include_directories(xpcommon PUBLIC "${XPILOT5_SRC_DIR}/common/web")
endif()
if(EXISTS "${XPILOT5_SRC_DIR}/common/fltk-widgets")
    target_include_directories(xpcommon PUBLIC "${XPILOT5_SRC_DIR}/common/fltk-widgets")
endif()
if(EXISTS "${XPILOT5_SRC_DIR}/common/xp-flwidgets")
    target_include_directories(xpcommon PUBLIC "${XPILOT5_SRC_DIR}/common/xp-flwidgets")
endif()

# -------------------------
# serverlib library
# -------------------------
file(GLOB XP_SERVERLIB_CPP CONFIGURE_DEPENDS
    "${XPILOT5_SRC_DIR}/serverlib/*.cpp"
)

add_library(xpserverlib STATIC ${XP_SERVERLIB_CPP})

target_include_directories(xpserverlib
    PUBLIC
        "${XPILOT5_SRC_DIR}/serverlib"
        "${XPILOT5_SRC_DIR}/common"
        "${XPILOT5_GENERATED_DIR}"
        ${X11_INCLUDE_DIR}
)

target_link_libraries(xpserverlib
    PUBLIC
        xpcommon
        ${X11_LIBRARIES}
)

# -------------------------
# client
# -------------------------
file(GLOB XP_CLIENT_CPP CONFIGURE_DEPENDS
    "${XPILOT5_SRC_DIR}/client/*.cpp"
)

add_executable(xpilotclient ${XP_CLIENT_CPP})

target_include_directories(xpilotclient
    PRIVATE
        "${XPILOT5_SRC_DIR}/client"
        "${XPILOT5_SRC_DIR}/common"
        "${XPILOT5_SRC_DIR}/serverlib"
        "${XPILOT5_GENERATED_DIR}"
        ${X11_INCLUDE_DIR}
)

target_link_libraries(xpilotclient
    PRIVATE
        xpcommon
        ${X11_LIBRARIES}
)

if(OpenAL_FOUND AND XPILOT5_ENABLE_CLIENT_SOUND)
    target_compile_definitions(xpilotclient PRIVATE SOUND)
    target_link_libraries(xpilotclient PRIVATE OpenAL::OpenAL)
endif()

# -------------------------
# server
# -------------------------
file(GLOB XP_SERVER_CPP CONFIGURE_DEPENDS
    "${XPILOT5_SRC_DIR}/server/*.cpp"
)

add_executable(xpilotserver ${XP_SERVER_CPP})

target_include_directories(xpilotserver
    PRIVATE
        "${XPILOT5_SRC_DIR}/server"
        "${XPILOT5_SRC_DIR}/serverlib"
        "${XPILOT5_SRC_DIR}/common"
        "${XPILOT5_GENERATED_DIR}"
        ${X11_INCLUDE_DIR}
)

target_link_libraries(xpilotserver
    PRIVATE
        xpserverlib
        xpcommon
        ${X11_LIBRARIES}
)

if(XPILOT5_ENABLE_SERVER_SOUND)
    target_compile_definitions(xpilotserver PRIVATE SOUND)
endif()

# -------------------------
# scoreserver
# -------------------------
if(XPILOT5_BUILD_SCORESERVER)
    file(GLOB XP_SCORESERVER_CPP CONFIGURE_DEPENDS
        "${XPILOT5_SRC_DIR}/scoreserver/*.cpp"
    )

    if(NOT WIN32)
        list(REMOVE_ITEM XP_SCORESERVER_CPP
            "${XPILOT5_SRC_DIR}/scoreserver/ScoreServerW32.cpp"
        )
    endif()

    if(XP_SCORESERVER_CPP)
        add_executable(xpscoreserver ${XP_SCORESERVER_CPP})

        target_include_directories(xpscoreserver
            PRIVATE
                "${XPILOT5_SRC_DIR}/scoreserver"
                "${XPILOT5_SRC_DIR}/serverlib"
                "${XPILOT5_SRC_DIR}/common"
                "${XPILOT5_GENERATED_DIR}"
                ${X11_INCLUDE_DIR}
        )

        target_link_libraries(xpscoreserver
            PRIVATE
                xpserverlib
                xpcommon
                ${X11_LIBRARIES}
        )
    endif()
endif()

# -------------------------
# control/editor (optional)
# -------------------------
if(XPILOT5_BUILD_CONTROL AND FLTK_FOUND)
    file(GLOB XP_CONTROL_CPP CONFIGURE_DEPENDS
        "${XPILOT5_SRC_DIR}/control/*.cpp"
    )

    if(XP_CONTROL_CPP)
        add_executable(xpilot ${XP_CONTROL_CPP})

        target_include_directories(xpilot
            PRIVATE
                "${XPILOT5_SRC_DIR}/control"
                "${XPILOT5_SRC_DIR}/common"
                "${XPILOT5_SRC_DIR}/serverlib"
                "${XPILOT5_GENERATED_DIR}"
                ${X11_INCLUDE_DIR}
                ${FLTK_INCLUDE_DIR}
        )

        target_link_libraries(xpilot
            PRIVATE
                xpserverlib
                xpcommon
                ${X11_LIBRARIES}
                ${FLTK_LIBRARIES}
        )

        if(PNG_FOUND)
            target_link_libraries(xpilot PRIVATE PNG::PNG)
        endif()

        if(ZLIB_FOUND)
            target_link_libraries(xpilot PRIVATE ZLIB::ZLIB)
        endif()
    endif()
endif()

# -------------------------
# install
# -------------------------
install(TARGETS xpilotclient xpilotserver
    RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR}
)

if(TARGET xpscoreserver)
    install(TARGETS xpscoreserver
        RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR}
    )
endif()

if(TARGET xpilot)
    install(TARGETS xpilot
        RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR}
    )
endif()

# Install runtime assets conservatively.
if(EXISTS "${XPILOT5_LIB_DIR}")
    install(DIRECTORY "${XPILOT5_LIB_DIR}/"
        DESTINATION "${CMAKE_INSTALL_DATADIR}/xpilot5"
    )
endif()

# Optional docs
if(EXISTS "${CMAKE_SOURCE_DIR}/doc")
    install(DIRECTORY "${CMAKE_SOURCE_DIR}/doc/"
        DESTINATION "${CMAKE_INSTALL_DATADIR}/doc/xpilot5"
    )
endif()

message(STATUS "X11 found: ${X11_FOUND}")
message(STATUS "FLTK found: ${FLTK_FOUND}")
message(STATUS "OpenAL found: ${OpenAL_FOUND}")
