#ifndef TEST_STUB_LVARRAY_H
#define TEST_STUB_LVARRAY_H

#include <vector>

template <typename T>
class LVArray {
    std::vector<T> _v;
public:
    int length() const { return static_cast<int>(_v.size()); }
    T & operator[](int i) { return _v[static_cast<size_t>(i)]; }
    const T & operator[](int i) const { return _v[static_cast<size_t>(i)]; }
    void add(const T & item) { _v.push_back(item); }
    void insert(int pos, const T & item) {
        _v.insert(_v.begin() + pos, item);
    }
};

#endif
