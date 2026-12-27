#ifndef TEST_STUB_LVSTRING_H
#define TEST_STUB_LVSTRING_H

#include <string>
#include <vector>

class lString32 {
    std::string _s;
};

class lString32Collection {
    std::vector<lString32> _v;
public:
    int length() const { return static_cast<int>(_v.size()); }
    const lString32 & at(int i) const { return _v[static_cast<size_t>(i)]; }
};

#endif
