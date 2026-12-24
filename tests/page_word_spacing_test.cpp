#include "knuthpagespacing.h"

#include <cassert>

int main() {
    KnuthPageSpacingAccumulator page;
    page.add(6 * 64, 6);
    page.add(8 * 64, 2);
    assert(page.gapCount() == 8);
    assert(page.targetX64() == (6 * 6 + 8 * 2) * 64 / 8);

    assert(knuthPageSpacingDeviationCost(7 * 64, 7 * 64, 5) == 0);
    assert(knuthPageSpacingDeviationCost(8 * 64, 7 * 64, 5) ==
            5LL * 64 * 64);

    const int target_width = 500;
    const int natural_width = 480;
    assert(knuthOpticalLineAdjustment(target_width, natural_width, 0) == 20);
    assert(knuthOpticalLineAdjustment(target_width, natural_width, 8) == 28);

    // Differential tests for KnuthFlowPageIndex and KnuthPageTargetIndex
    // against the original linear-scan semantics.
    struct TestPage {
        bool normal;
        int flow;
        int start;
        int height;
        int target_x64;
    };
    const auto verifyLayout = [](const std::vector<TestPage> & pages,
                                 const std::vector<int> & query_ys) {
        KnuthFlowPageIndex flow_idx;
        KnuthPageTargetIndex target_idx;
        target_idx.reset((int)pages.size());
        for ( size_t p = 0; p < pages.size(); p++ ) {
            if ( pages[p].normal ) {
                flow_idx.addPage(pages[p].flow, pages[p].start,
                                 pages[p].height, (int)p);
                target_idx.addNormalPage(pages[p].start, pages[p].height,
                                         pages[p].target_x64);
            }
        }
        assert(target_idx.sourceLength() == (int)pages.size());

        for ( size_t qi = 0; qi < query_ys.size(); qi++ ) {
            int y = query_ys[qi];
            for ( int flow = -1; flow <= 3; flow++ ) {
                int naive_page = -1;
                for ( size_t p = 0; p < pages.size(); p++ ) {
                    if ( !pages[p].normal || pages[p].flow != flow )
                        continue;
                    if ( y >= pages[p].start &&
                            y < pages[p].start + pages[p].height ) {
                        naive_page = (int)p;
                        break;
                    }
                }
                assert(flow_idx.findPage(flow, y) == naive_page);
            }

            int naive_target = -1;
            for ( size_t p = 0; p < pages.size(); p++ ) {
                if ( !pages[p].normal )
                    continue;
                if ( pages[p].start <= y )
                    naive_target = pages[p].target_x64;
                if ( y >= pages[p].start &&
                        y < pages[p].start + pages[p].height ) {
                    naive_target = pages[p].target_x64;
                    break;
                }
            }
            assert(target_idx.findTarget(y) == naive_target);
        }
    };

    // Empty and cover-only layouts
    verifyLayout({}, {-10, 0, 100});
    verifyLayout({{false, 0, 0, 1000, -1}}, {-10, 0, 500, 1500});

    // Normal monotonic pages with cover, gaps, and sequential + random jumps
    verifyLayout({
        {false, 0, 0, 1600, -1},
        {true,  0, 0, 1000, 420},
        {true,  0, 1000, 1000, 450},
        {true,  0, 2200, 800, 500},
        {true,  0, 3000, 0, 510},
        {true,  0, 3500, 1000, 480},
    }, {-5, 0, 1, 999, 1000, 1500, 1999, 2000, 2199, 2200, 2999, 3000, 3250,
        3500, 4499, 4500, 5000, 1200, 0, 3600});

    // Overlapping and out-of-order pages (must fall back to exact linear scan)
    verifyLayout({
        {true, 0, 0, 1000, 400},
        {true, 0, 800, 1000, 460},
        {true, 0, 1800, 1000, 520},
        {true, 1, 0, 900, 600},
        {true, 1, 900, 900, 640},
        {true, 0, 400, 600, 480},
    }, {-1, 0, 400, 799, 800, 900, 999, 1000, 1799, 1800, 2799, 2800});

    // Multi-flow monotonic pages with cover
    verifyLayout({
        {false, 0, 0, 1200, -1},
        {true,  0, 0, 1000, 410},
        {true,  0, 1000, 1000, 420},
        {true,  1, 0, 500, 700},
        {true,  1, 500, 500, 720},
        {true,  2, 200, 400, 800},
    }, {-10, 0, 200, 499, 500, 600, 999, 1000, 1999, 2000});

    // Deterministic randomized trials (monotonic and non-monotonic)
    unsigned int seed = 0x5EED1234U;
    const auto nextRand = [&seed]() -> unsigned int {
        seed = seed * 1664525U + 1013904223U;
        return seed >> 8;
    };
    for ( int trial = 0; trial < 40; trial++ ) {
        std::vector<TestPage> pages;
        int y_cursor = 0;
        int count = 1 + (int)(nextRand() % 25);
        bool monotonic_trial = (trial % 2 == 0);
        for ( int p = 0; p < count; p++ ) {
            TestPage pg;
            pg.normal = (nextRand() % 8 != 0);
            pg.flow = monotonic_trial ? 0 : (int)(nextRand() % 3);
            if ( monotonic_trial ) {
                y_cursor += (int)(nextRand() % 40);
                pg.start = y_cursor;
                pg.height = (int)(nextRand() % 120);
                y_cursor += pg.height;
            } else {
                pg.start = (int)(nextRand() % 600);
                pg.height = (int)(nextRand() % 150);
            }
            pg.target_x64 = (nextRand() % 5 == 0) ? -1 : (300 + (int)(nextRand() % 400));
            pages.push_back(pg);
        }
        std::vector<int> queries;
        for ( int q = -10; q < y_cursor + 40; q += 17 )
            queries.push_back(q);
        for ( int q = 0; q < 20; q++ )
            queries.push_back((int)(nextRand() % (unsigned int)(y_cursor + 100)) - 10);
        verifyLayout(pages, queries);
    }

    return 0;
}
