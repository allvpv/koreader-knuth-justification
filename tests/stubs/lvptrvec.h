#ifndef TEST_STUB_LVPTRVEC_H
#define TEST_STUB_LVPTRVEC_H

#include <cstddef>
#include <vector>

// Matches crengine's LVPtrVector copy constructor semantics (new T(*v[i]))
// and owning destructor (delete each item on clear/destruction).
template <class T, bool ownItems = true>
class LVPtrVector {
    std::vector<T *> _list;
    LVPtrVector & operator=(LVPtrVector &) { return *this; }
public:
    LVPtrVector() {}
    LVPtrVector(const LVPtrVector & v) {
        _list.reserve(v._list.size());
        for ( size_t i = 0; i < v._list.size(); i++ )
            _list.push_back(new T(*v._list[i]));
    }
    ~LVPtrVector() { clear(); }
    int length() const { return static_cast<int>(_list.size()); }
    bool empty() const { return _list.empty(); }
    void reserve(int n) { _list.reserve(static_cast<size_t>(n)); }
    void add(T * item) { _list.push_back(item); }
    T * get(int pos) const { return _list[static_cast<size_t>(pos)]; }
    T * operator[](int pos) const { return _list[static_cast<size_t>(pos)]; }
    T * remove(int pos) {
        T * item = _list[static_cast<size_t>(pos)];
        _list.erase(_list.begin() + pos);
        return item;
    }
    void clear() {
        if ( ownItems ) {
            for ( size_t i = _list.size(); i > 0; --i )
                delete _list[i - 1];
        }
        _list.clear();
    }
};

#endif
