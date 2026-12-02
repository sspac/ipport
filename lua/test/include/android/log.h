/* host test: the Android log goes to stdout */
#pragma once
#include <stdio.h>
#include <stdarg.h>
#define ANDROID_LOG_INFO 4
static inline int __android_log_print(int prio, const char *tag, const char *fmt, ...) {
    (void) prio; va_list ap; va_start(ap, fmt); printf("[%s] ", tag); vprintf(fmt, ap); printf("\n"); va_end(ap); return 0;
}
