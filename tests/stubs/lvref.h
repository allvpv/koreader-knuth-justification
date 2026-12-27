#ifndef TEST_STUB_LVREF_H
#define TEST_STUB_LVREF_H

#include <cstddef>

class LVRefCounter {};

template <typename T>
class LVFastRef {
    T * _ptr;
public:
    LVFastRef(T * ptr = NULL) : _ptr(ptr) {}
    bool isNull() const { return _ptr == NULL; }
    T * get() const { return _ptr; }
};

#endif
