# Patch the Aurora presentation code for the Dawn WebGPU C++ status API.
#
# Dawn changed Surface::Present() from ConvertibleStatus to the strongly typed
# wgpu::Status enum. Keep this compatibility adjustment local to the build
# tree so the pinned Aurora submodule remains untouched.
set(_aurora_root "${CMAKE_CURRENT_LIST_DIR}/../extern/aurora")
set(_aurora_present_sources
    "${_aurora_root}/lib/aurora.cpp"
    "${_aurora_root}/lib/gfx/present_target.cpp"
)

set(_aurora_patch_count 0)
foreach (_source IN LISTS _aurora_present_sources)
    if (NOT EXISTS "${_source}")
        continue()
    endif ()

    file(READ "${_source}" _content)
    set(_source_changed FALSE)

    string(FIND "${_content}" "wgpu::ConvertibleStatus status = wgpu::Status::Error;" _old_type_pos)
    if (NOT _old_type_pos EQUAL -1)
        string(REPLACE
            "wgpu::ConvertibleStatus status = wgpu::Status::Error;"
            "wgpu::Status status = wgpu::Status::Error;"
            _content "${_content}")
        set(_source_changed TRUE)
    endif ()

    string(FIND "${_content}" "if (status)" _old_check_pos)
    if (NOT _old_check_pos EQUAL -1)
        string(REPLACE
            "if (status)"
            "if (status == wgpu::Status::Success)"
            _content "${_content}")
        set(_source_changed TRUE)
    endif ()

    if (_source_changed)
        file(WRITE "${_source}" "${_content}")
        math(EXPR _aurora_patch_count "${_aurora_patch_count} + 1")
        message(STATUS "dusklight: Patched Aurora Surface::Present() for Dawn wgpu::Status API: ${_source}")
    endif ()

    string(FIND "${_content}" "wgpu::ConvertibleStatus status" _remaining_old_type)
    if (NOT _remaining_old_type EQUAL -1)
        message(FATAL_ERROR "dusklight: Unsupported Aurora Dawn status API in ${_source}")
    endif ()
    string(FIND "${_content}" "if (status)" _remaining_old_check)
    if (NOT _remaining_old_check EQUAL -1)
        message(FATAL_ERROR "dusklight: Aurora Surface::Present() still uses an implicit status check in ${_source}")
    endif ()
endforeach ()

if (_aurora_patch_count EQUAL 0)
    message(STATUS "dusklight: Aurora Dawn status compatibility patch not needed")
endif ()
