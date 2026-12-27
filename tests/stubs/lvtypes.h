#ifndef TEST_STUB_LVTYPES_H
#define TEST_STUB_LVTYPES_H

#include <cstdint>
#include <cstdlib>

typedef int8_t lInt8;
typedef int16_t lInt16;
typedef uint16_t lUInt16;
typedef int32_t lInt32;
typedef uint32_t lUInt32;

template <typename T>
inline T * cr_realloc(T * ptr, size_t count) {
    return static_cast<T *>(std::realloc(ptr, count * sizeof(T)));
}

class SerialBuf {};

class CRTimerUtil {
public:
    void restart(int) {}
};

#endif
