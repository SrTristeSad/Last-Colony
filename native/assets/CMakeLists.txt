cmake_minimum_required(VERSION 3.16)
project(LastColonyAssetProbe LANGUAGES CXX)
find_package(OpenSceneGraph REQUIRED COMPONENTS osg osgDB)
find_package(Bullet REQUIRED)
add_executable(lc_asset_probe probe.cpp)
target_compile_features(lc_asset_probe PRIVATE cxx_std_17)
target_include_directories(lc_asset_probe PRIVATE
    ${OPENSCENEGRAPH_INCLUDE_DIRS} ${BULLET_INCLUDE_DIRS}
    ${CMAKE_CURRENT_SOURCE_DIR}/../../engine/openmw/components/resource
    ${CMAKE_CURRENT_SOURCE_DIR}/../../engine/openmw/apps/openmw/mwrender)
target_link_libraries(lc_asset_probe PRIVATE ${OPENSCENEGRAPH_LIBRARIES} ${BULLET_LIBRARIES})
