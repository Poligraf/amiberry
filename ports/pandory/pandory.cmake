# Pandory DX build: included by the top-level CMakeLists.txt when -DPANDORY=ON.
#   cmake -S . -B build/pandory -G Ninja -DCMAKE_TOOLCHAIN_FILE=ports/pandory/gcc13_armhf.cmake -DPANDORY=ON \
#         -DPANDORY_SDK=<pandorydx-toolchain> -DPANDORY_CXXRT=<cxxrt>/inst -DPANDORY_DEPS=<deps.sh output> \
#         -DPANDORY_SDL2_INCLUDE=<SDL-2.0.7>/include -DCMAKE_BUILD_TYPE=Release
foreach(v PANDORY_SDK PANDORY_CXXRT PANDORY_DEPS PANDORY_SDL2_INCLUDE)
  if(NOT ${v})
    message(FATAL_ERROR "${v} is not set (see the top of ports/pandory/pandory.cmake)")
  endif()
endforeach()
if(NOT EXISTS "${PANDORY_SDL2_INCLUDE}/SDL.h")
  message(FATAL_ERROR "${PANDORY_SDL2_INCLUDE}/SDL.h not found: git clone --depth 1 --branch release-2.0.7 https://github.com/libsdl-org/SDL and give its include/ folder")
endif()
set(PANDORY_LIBS "${PANDORY_SDK}/libraries_from_pandoradx")
set(PANDORY_SDL2_LIB       "${PANDORY_LIBS}/libSDL2-2.0.so.0")
set(PANDORY_SDL2_IMAGE_LIB "${PANDORY_LIBS}/libSDL2_image-2.0.so.0")
foreach(f "${PANDORY_SDL2_LIB}" "${PANDORY_SDL2_IMAGE_LIB}" "${PANDORY_DEPS}/lib/libFLAC.a")
  if(NOT EXISTS "${f}")
    message(FATAL_ERROR "missing ${f}")
  endif()
endforeach()
# SDL_image 2.0.1 headers (the device's library is that version) come from deps.sh's include folder.
set(SDL2_INCLUDE_DIRS "${PANDORY_SDL2_INCLUDE}" "${PANDORY_DEPS}/include" "${PANDORY_DEPS}/include/SDL2" "${PANDORY_DEPS}/include/freetype2")
set(SDL2IMAGE_LIBRARIES "${PANDORY_SDL2_IMAGE_LIB}")
include_directories(${SDL2_INCLUDE_DIRS})
# libguisan finds SDL_image's header through SDL2_INCLUDE_DIRS too (set above, before add_subdirectory)
# The rest of the compile flags: the toolchain file (cortex-a7, NEON, -fsigned-char, -O3 from the top-level file).
add_compile_options(-Wno-narrowing -include ${CMAKE_CURRENT_LIST_DIR}/sdl207_compat.h)
