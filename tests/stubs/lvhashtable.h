#ifndef TEST_STUB_LVHASHTABLE_H
#define TEST_STUB_LVHASHTABLE_H

template <typename K, typename V>
class LVHashTable {
public:
    V get(const K &) const { return V(); }
    void set(const K &, const V &) {}
};

#endif
