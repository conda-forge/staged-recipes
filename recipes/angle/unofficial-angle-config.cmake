get_filename_component(_angle_prefix "${CMAKE_CURRENT_LIST_DIR}/../.." ABSOLUTE)
foreach(_library IN ITEMS EGL GLESv2)
    if(NOT TARGET unofficial::angle::lib${_library})
        add_library(unofficial::angle::lib${_library} SHARED IMPORTED)
        if(WIN32)
            set_target_properties(unofficial::angle::lib${_library} PROPERTIES
                IMPORTED_LOCATION "${_angle_prefix}/bin/lib${_library}_angle.dll"
                IMPORTED_IMPLIB "${_angle_prefix}/lib/lib${_library}_angle.lib")
        else()
            set_target_properties(unofficial::angle::lib${_library} PROPERTIES
                IMPORTED_LOCATION "${_angle_prefix}/lib/lib${_library}_angle${CMAKE_SHARED_LIBRARY_SUFFIX}")
        endif()
        set_target_properties(unofficial::angle::lib${_library} PROPERTIES
            INTERFACE_INCLUDE_DIRECTORIES "${_angle_prefix}/include/angle")
    endif()
endforeach()
