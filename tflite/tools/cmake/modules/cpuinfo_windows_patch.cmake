# The pinned cpuinfo revision uses the Windows max macro, which is unavailable
# when the parent project defines NOMINMAX. Apply this after population so both
# fresh downloads and existing build directories receive the same fix.
function(tflite_patch_cpuinfo_windows source_dir)
  set(source_file "${source_dir}/src/x86/windows/init.c")
  file(READ "${source_file}" original)
  set(old [=[max(x86_processor.topology.thread_bits_offset + x86_processor.topology.thread_bits_length,
		    x86_processor.topology.core_bits_offset + x86_processor.topology.core_bits_length)]=])
  set(new [=[/* Avoid the Windows max macro: callers may define NOMINMAX. */
		((x86_processor.topology.thread_bits_offset + x86_processor.topology.thread_bits_length) >
		 (x86_processor.topology.core_bits_offset + x86_processor.topology.core_bits_length)
		 ? (x86_processor.topology.thread_bits_offset + x86_processor.topology.thread_bits_length)
		 : (x86_processor.topology.core_bits_offset + x86_processor.topology.core_bits_length))]=])
  string(FIND "${original}" "${new}" already_patched)
  string(FIND "${original}" "${old}" patch_position)
  if(patch_position EQUAL -1 AND already_patched EQUAL -1)
    message(FATAL_ERROR
      "cpuinfo Windows source changed; review cpuinfo_windows_patch.cmake")
  endif()
  string(REPLACE "${old}" "${new}" patched "${original}")
  # The same file also uses max twice to size Windows topology buffers.
  string(REPLACE "max(cores_info_size, packages_info_size)"
    "(cores_info_size > packages_info_size ? cores_info_size : packages_info_size)"
    patched "${patched}")
  if(patched MATCHES "(^|[^A-Za-z0-9_])max\\(")
    message(FATAL_ERROR
      "Unpatched max call in cpuinfo Windows source; review cpuinfo_windows_patch.cmake")
  endif()
  if(NOT original STREQUAL patched)
    file(WRITE "${source_file}" "${patched}")
  endif()
endfunction()
