cmake_minimum_required(VERSION 3.22.1)
project("arp_helper")

add_library(arp_helper SHARED src/main/cpp/arp_helper.cpp)

find_library(log-lib log)
target_link_libraries(arp_helper ${log-lib})
