QT += core gui qml quick quickcontrols2
TEMPLATE = lib
CONFIG += shared release c++17
CONFIG -= debug debug_and_release
TARGET = KumareQt
SOURCES += host.cpp
win32:LIBS += -lwinmm
