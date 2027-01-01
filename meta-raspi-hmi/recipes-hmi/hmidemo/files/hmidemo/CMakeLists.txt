cmake_minimum_required(VERSION 3.21)

project(hmidemo VERSION 2.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

include(GNUInstallDirs)
find_package(Qt6 6.8 REQUIRED COMPONENTS
    Core Gui Qml Quick Network DBus Svg Location Positioning Multimedia ShaderTools)
qt_standard_project_setup(REQUIRES 6.8)

qt_add_executable(hmidemo src/main.cpp src/iconprovider.cpp src/iconprovider.h)
target_include_directories(hmidemo PRIVATE src)
target_compile_definitions(hmidemo PRIVATE HMI_VERSION="${PROJECT_VERSION}")

file(GLOB qml_files RELATIVE ${CMAKE_CURRENT_SOURCE_DIR} CONFIGURE_DEPENDS qml/*.qml qml/apps/*.qml)
file(GLOB resources RELATIVE ${CMAKE_CURRENT_SOURCE_DIR} CONFIGURE_DEPENDS
    icons/*.svg art/*.svg fonts/*.ttf)

# The QML types are named after the files, without the folder.
foreach(file IN LISTS qml_files)
    get_filename_component(name ${file} NAME)
    set_source_files_properties(${file} PROPERTIES QT_RESOURCE_ALIAS ${name})
endforeach()
foreach(singleton Theme Store Vehicle Navigator Weather Player)
    set_source_files_properties(qml/${singleton}.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)
endforeach()

qt_add_qml_module(hmidemo
    URI HmiDemo
    VERSION 1.0
    QML_FILES ${qml_files}
    SOURCES
        src/gpsclient.cpp src/gpsclient.h
        src/musiclibrary.cpp src/musiclibrary.h
        src/networkmanager.cpp src/networkmanager.h
        src/systemcontrol.cpp src/systemcontrol.h
        src/systeminfo.cpp src/systeminfo.h
    RESOURCES ${resources}
)

qt_add_shaders(hmidemo "hmidemo_shaders"
    PREFIX /qt/qml/HmiDemo
    FILES shaders/night.frag
)

target_link_libraries(hmidemo PRIVATE
    Qt6::Core Qt6::Gui Qt6::Qml Qt6::Quick Qt6::Network Qt6::DBus Qt6::Svg
    Qt6::Location Qt6::Positioning Qt6::Multimedia)

install(TARGETS hmidemo RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR})
