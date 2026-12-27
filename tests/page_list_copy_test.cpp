#include "lvpagesplitter.h"

#include <cassert>

int main() {
    // 1. Copy LVRendPageList containing pages with empty, single, and multi-entry
    //    CompactArray footnotes, then clear the original before destroying the copy.
    LVRendPageList pages;
    pages.add(new LVRendPageInfo(1600)); // cover, no footnotes

    LVRendPageInfo * p1 = new LVRendPageInfo(0, 1200, 1);
    p1->word_spacing_target_x64 = 480;
    p1->footnotes.add(LVPageFootNoteInfo(10000, 120));
    pages.add(p1);

    LVRendPageInfo * p2 = new LVRendPageInfo(1200, 1100, 2);
    p2->word_spacing_target_x64 = 512;
    for ( int i = 0; i < 6; i++ )
        p2->footnotes.add(LVPageFootNoteInfo(20000 + i * 100, 80 + i));
    pages.add(p2);

    LVRendPageInfo * p3 = new LVRendPageInfo(2300, 1400, 3);
    p3->word_spacing_target_x64 = 460;
    pages.add(p3);

    {
        LVRendPageList copy(pages);
        assert(copy.length() == 4);
        assert(copy[0]->footnotes.length() == 0);
        assert(copy[1]->footnotes.length() == 1);
        assert(copy[1]->footnotes[0].start == 10000);
        assert(copy[1]->footnotes[0].height == 120);
        assert(copy[2]->footnotes.length() == 6);
        for ( int i = 0; i < 6; i++ ) {
            assert(copy[2]->footnotes[i].start == 20000 + i * 100);
            assert(copy[2]->footnotes[i].height == 80 + i);
        }
        assert(copy[3]->footnotes.length() == 0);

        // Mutating copy must not affect original.
        copy[1]->footnotes[0].height = 999;
        assert(pages[1]->footnotes[0].height == 120);

        // Clearing original (as moveRendPages() did) must leave copy valid.
        pages.clear();
        assert(copy[1]->footnotes[0].start == 10000);
        assert(copy[1]->footnotes[0].height == 999);
        assert(copy[2]->footnotes[5].start == 20500);
        assert(copy[2]->footnotes[5].height == 85);
    }

    // 2. CompactArray copy-assignment edge cases (empty, non-empty, self-assign).
    CompactArray<LVPageFootNoteInfo, 1, 4> a;
    CompactArray<LVPageFootNoteInfo, 1, 4> b;
    b = a; // empty -> empty
    assert(b.empty());

    a.add(LVPageFootNoteInfo(10, 20));
    a.add(LVPageFootNoteInfo(30, 40));
    b = a; // non-empty -> empty
    assert(b.length() == 2);
    assert(b[0].start == 10 && b[1].height == 40);

    // Self-assignment must preserve data without freeing it.
    CompactArray<LVPageFootNoteInfo, 1, 4> & alias = b;
    b = alias;
    assert(b.length() == 2);
    assert(b[0].start == 10 && b[1].height == 40);

    // Overwriting non-empty with non-empty, then with empty.
    CompactArray<LVPageFootNoteInfo, 1, 4> c;
    c.add(LVPageFootNoteInfo(77, 88));
    b = c;
    assert(b.length() == 1);
    assert(b[0].start == 77 && b[0].height == 88);

    c.clear();
    b = c; // cleared -> non-empty
    assert(b.empty());

    return 0;
}
