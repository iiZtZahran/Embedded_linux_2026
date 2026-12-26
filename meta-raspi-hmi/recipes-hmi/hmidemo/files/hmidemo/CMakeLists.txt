cmake_minimum_required(VERSION 3.21)

project(hmidemo VERSION 1.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)

include(GNUInstallDirs)
find_package(Qt6 6.4 REQUIRED COMPONENTS Core Gui Qml Quick)

qt_add_executable(hmidemo main.cpp)

qt_add_qml_module(hmidemo
    URI HmiDemo
    VERSION 1.0
    # The default prefix differs between Qt 6.4 and later versions.
    RESOURCE_PREFIX /qt/qml
    QML_FILES
        Main.qml
        IconButton.qml
        LevelGauge.qml
        RateDial.qml
    SOURCES
        systemcontrol.cpp
        systemcontrol.h
    RESOURCES
        images/powerbutton.png
        images/restart.png
        images/terminal.png
)

target_link_libraries(hmidemo PRIVATE Qt6::Core Qt6::Gui Qt6::Qml Qt6::Quick)

install(TARGETS hmidemo RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR})
