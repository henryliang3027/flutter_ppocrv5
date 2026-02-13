project(flutter_ppocrv5)

cmake_minimum_required(VERSION 3.10)

set(OpenCV_DIR ${CMAKE_SOURCE_DIR}/opencv-mobile-4.13.0-android/sdk/native/jni)
find_package(OpenCV REQUIRED core imgproc highgui)

set(ncnn_DIR ${CMAKE_SOURCE_DIR}/ncnn-20260113-android-vulkan/${ANDROID_ABI}/lib/cmake/ncnn)
find_package(ncnn REQUIRED)

add_library(flutter_ppocrv5 SHARED ppocrv5_jni.cpp ppocrv5.cpp)

target_link_libraries(flutter_ppocrv5 ncnn ${OpenCV_LIBS} android log)
