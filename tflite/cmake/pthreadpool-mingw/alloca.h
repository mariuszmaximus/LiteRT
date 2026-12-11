// MinGW exposes alloca through malloc.h instead of a separate alloca.h.
// This compatibility header is private to the pthreadpool target on MinGW.
#ifndef TFLITE_CMAKE_PTHREADPOOL_MINGW_ALLOCA_H_
#define TFLITE_CMAKE_PTHREADPOOL_MINGW_ALLOCA_H_

#include <malloc.h>

#endif  // TFLITE_CMAKE_PTHREADPOOL_MINGW_ALLOCA_H_
