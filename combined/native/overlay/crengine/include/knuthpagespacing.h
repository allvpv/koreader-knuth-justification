/** \file knuthpagespacing.h
    \brief Small, testable page-level word-spacing objective helpers.
*/

#ifndef __KNUTH_PAGE_SPACING_H_INCLUDED__
#define __KNUTH_PAGE_SPACING_H_INCLUDED__

#include <cstddef>
#include <vector>

class KnuthPageSpacingAccumulator {
    long long _weighted_sum;
    int _gap_count;
public:
    KnuthPageSpacingAccumulator() : _weighted_sum(0), _gap_count(0) {}

    void add(int visible_space_x64, int gaps) {
        if ( visible_space_x64 <= 0 || gaps <= 0 )
            return;
        _weighted_sum += (long long)visible_space_x64 * gaps;
        _gap_count += gaps;
    }

    int targetX64() const {
        if ( _gap_count <= 0 )
            return -1;
        return (int)((_weighted_sum + _gap_count / 2) / _gap_count);
    }

    int gapCount() const { return _gap_count; }
};

struct KnuthPageSpan {
    int start;
    int end;
    int page_index;
    KnuthPageSpan(int s, int e, int idx) : start(s), end(e), page_index(idx) {}
};

// Fast per-flow page lookup for LVRendPageContext::split().
// Uses an O(1) sequential cursor + O(log P) binary search when a flow's normal
// page spans are strictly monotonic and non-overlapping, and falls back to the
// exact original linear scan otherwise.
class KnuthFlowPageIndex {
    struct FlowSpans {
        std::vector<KnuthPageSpan> spans;
        bool monotonic;
        size_t cursor;
        FlowSpans() : monotonic(true), cursor(0) {}
    };
    std::vector<FlowSpans> _flows;

public:
    void addPage(int flow, int start, int height, int page_index) {
        if ( flow < 0 || height <= 0 )
            return;
        if ( (size_t)flow >= _flows.size() )
            _flows.resize((size_t)flow + 1);
        FlowSpans & bucket = _flows[(size_t)flow];
        int end = start + height;
        if ( !bucket.spans.empty() && start < bucket.spans.back().end )
            bucket.monotonic = false;
        bucket.spans.push_back(KnuthPageSpan(start, end, page_index));
    }

    int findPage(int flow, int y) {
        if ( flow < 0 || (size_t)flow >= _flows.size() )
            return -1;
        FlowSpans & bucket = _flows[(size_t)flow];
        const std::vector<KnuthPageSpan> & spans = bucket.spans;
        if ( spans.empty() )
            return -1;
        if ( !bucket.monotonic ) {
            for ( size_t i = 0; i < spans.size(); i++ ) {
                if ( y >= spans[i].start && y < spans[i].end )
                    return spans[i].page_index;
            }
            return -1;
        }
        size_t cur = bucket.cursor;
        if ( cur < spans.size() && y >= spans[cur].start ) {
            if ( y < spans[cur].end )
                return spans[cur].page_index;
            if ( cur + 1 < spans.size() &&
                    y >= spans[cur + 1].start && y < spans[cur + 1].end ) {
                bucket.cursor = cur + 1;
                return spans[cur + 1].page_index;
            }
        }
        size_t lo = 0;
        size_t hi = spans.size();
        while ( lo < hi ) {
            size_t mid = lo + (hi - lo) / 2;
            if ( spans[mid].start <= y )
                lo = mid + 1;
            else
                hi = mid;
        }
        if ( lo == 0 )
            return -1;
        size_t idx = lo - 1;
        bucket.cursor = idx;
        if ( y >= spans[idx].start && y < spans[idx].end )
            return spans[idx].page_index;
        return -1;
    }
};

struct KnuthTargetSpan {
    int start;
    int end;
    int target_x64;
    KnuthTargetSpan(int s, int e, int t) : start(s), end(e), target_x64(t) {}
};

// Fast page word-spacing target lookup matching ldomDocument::getPageWordSpacingTargetX64().
// Uses an O(1) sequential cursor + O(log P) binary search when normal page spans
// have strictly increasing start coordinates and do not overlap, and falls back
// to the exact original linear scan otherwise (e.g. non-linear flows or overlaps).
class KnuthPageTargetIndex {
    std::vector<KnuthTargetSpan> _spans;
    bool _monotonic;
    size_t _cursor;
    int _source_length;

public:
    KnuthPageTargetIndex() : _monotonic(true), _cursor(0), _source_length(-1) {}

    void reset(int source_length) {
        _spans.clear();
        _monotonic = true;
        _cursor = 0;
        _source_length = source_length;
    }

    void clear() {
        _spans.clear();
        _monotonic = true;
        _cursor = 0;
        _source_length = -1;
    }

    int sourceLength() const { return _source_length; }

    void reserve(size_t n) { _spans.reserve(n); }

    void addNormalPage(int start, int height, int target_x64) {
        int end = start + height;
        if ( height < 0 )
            _monotonic = false;
        if ( !_spans.empty() ) {
            const KnuthTargetSpan & prev = _spans.back();
            if ( start <= prev.start || start < prev.end )
                _monotonic = false;
        }
        _spans.push_back(KnuthTargetSpan(start, end, target_x64));
    }

    int findTarget(int y) {
        if ( _spans.empty() )
            return -1;
        if ( !_monotonic ) {
            int nearest = -1;
            for ( size_t i = 0; i < _spans.size(); i++ ) {
                const KnuthTargetSpan & span = _spans[i];
                if ( span.start <= y )
                    nearest = span.target_x64;
                if ( y >= span.start && y < span.end )
                    return span.target_x64;
            }
            return nearest;
        }
        size_t cur = _cursor;
        if ( cur < _spans.size() && y >= _spans[cur].start ) {
            if ( cur + 1 == _spans.size() || y < _spans[cur + 1].start )
                return _spans[cur].target_x64;
            if ( cur + 2 == _spans.size() || y < _spans[cur + 2].start ) {
                _cursor = cur + 1;
                return _spans[cur + 1].target_x64;
            }
        }
        size_t lo = 0;
        size_t hi = _spans.size();
        while ( lo < hi ) {
            size_t mid = lo + (hi - lo) / 2;
            if ( _spans[mid].start <= y )
                lo = mid + 1;
            else
                hi = mid;
        }
        if ( lo == 0 )
            return -1;
        size_t idx = lo - 1;
        _cursor = idx;
        return _spans[idx].target_x64;
    }
};

inline int knuthOpticalLineAdjustment(int target_width, int natural_width,
                                      int hanging_width) {
    return target_width - (natural_width - hanging_width);
}

inline long long knuthPageSpacingDeviationCost(int visible_space_x64,
                                               int page_target_x64,
                                               int gaps) {
    if ( visible_space_x64 <= 0 || page_target_x64 <= 0 || gaps <= 0 )
        return 0;
    long long deviation = visible_space_x64 - page_target_x64;
    return (long long)gaps * deviation * deviation;
}

// Return the cumulative line-wide tracking offset at a glyph gap in the same
// 26.6 coordinate system used by HarfBuzz and FreeType. Keeping this as one
// accumulator for the complete line avoids restarting integer-pixel tracking
// at every separately drawn word.
inline int knuthDistributedTrackingX64(int total_width, int gap,
                                       int gap_count) {
    if ( gap_count <= 0 || gap <= 0 || total_width == 0 )
        return 0;
    if ( gap >= gap_count )
        return total_width * 64;
    return (int)((long long)total_width * 64 * gap / gap_count);
}

inline long long knuthTrackingMagnitudeCost(int tracking_basis_points) {
    long long magnitude = tracking_basis_points;
    // Tracking remains available as an emergency contraction mechanism, but
    // a break that fits through word spacing alone should normally win.
    return 4 * magnitude * magnitude;
}

// Choose one integer width for every visible word gap. Normal lines respect
// the configured upper bound; an emergency line may exceed it, because that
// is what emergency stretch means. When bounded negative tracking is
// available, round the gaps upward and use the continuous line pen to absorb
// the small overshoot. Otherwise round downward and leave at most gaps-1
// pixels of optical edge slack.
inline int knuthCommonSpaceTarget(int desired_space_total, int gaps,
                                  int minimum_space, int maximum_space,
                                  bool allow_emergency_stretch,
                                  int tracking_shrink_capacity) {
    if ( gaps <= 0 )
        return 0;
    int target = desired_space_total / gaps;
    if ( target < 1 )
        target = 1;
    bool common_interval = minimum_space <= maximum_space;
    if ( common_interval ) {
        if ( target < minimum_space )
            target = minimum_space;
        if ( !allow_emergency_stretch && target > maximum_space )
            target = maximum_space;
    }

    int upward = target + 1;
    int upward_overshoot = upward * gaps - desired_space_total;
    bool upward_allowed = !common_interval || allow_emergency_stretch ||
                          upward <= maximum_space;
    if ( upward_allowed && upward_overshoot > 0 &&
            upward_overshoot <= tracking_shrink_capacity )
        target = upward;
    return target;
}

#endif
