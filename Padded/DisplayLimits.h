#include <stdint.h>

// Only an unpublished buffer awaiting SetDisplay can exceed the normal
// 64 MiB limit. Bound that transient allocation to 80 MiB.
static int padded_wire_size(unsigned width, unsigned height, int pending)
{
    return width && height && width <= (pending ? 12288U : 8192U) && height <= 8192 &&
           (uint64_t)width * height <= (pending ? 20971520U : 16777216U);
}
