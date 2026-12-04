set(PLUGIN "Audiobook")

find_package(PkgConfig REQUIRED)
pkg_check_modules(GST REQUIRED gstreamer-1.0 gstreamer-pbutils-1.0 gstreamer-tag-1.0)
# Unpacking imported ZIPs. libminizip1 is on every UT image (Qt WebEngine needs it).
pkg_check_modules(MINIZIP REQUIRED minizip)

set(
    SRC
    plugin.cpp
    gstplayer.cpp
    discoverer.cpp
    library.cpp
    player.cpp
    mp4chapters.cpp
    bookfilter.cpp
    systemtheme.cpp
    importer.cpp
)

set(CMAKE_AUTOMOC ON)

add_library(${PLUGIN} MODULE ${SRC})
set_target_properties(${PLUGIN} PROPERTIES LIBRARY_OUTPUT_DIRECTORY ${PLUGIN})
set_target_properties(${PLUGIN} PROPERTIES CXX_STANDARD 17 CXX_STANDARD_REQUIRED ON)
target_include_directories(${PLUGIN} PRIVATE ${GST_INCLUDE_DIRS} ${MINIZIP_INCLUDE_DIRS})
find_package(Qt5DBus REQUIRED)
target_link_libraries(${PLUGIN} Qt5::Qml Qt5::Quick Qt5::DBus ${GST_LIBRARIES} ${MINIZIP_LIBRARIES})

execute_process(
    COMMAND dpkg-architecture -qDEB_HOST_MULTIARCH
    OUTPUT_VARIABLE ARCH_TRIPLET
    OUTPUT_STRIP_TRAILING_WHITESPACE
)

set(QT_IMPORTS_DIR "/lib/${ARCH_TRIPLET}")

install(TARGETS ${PLUGIN} DESTINATION ${QT_IMPORTS_DIR}/${PLUGIN}/)
install(FILES qmldir DESTINATION ${QT_IMPORTS_DIR}/${PLUGIN}/)
