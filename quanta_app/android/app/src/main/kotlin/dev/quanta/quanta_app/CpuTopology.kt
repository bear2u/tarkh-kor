package dev.quanta.quanta_app

internal object CpuTopology {
    /** Cores ranked fastest first, with a clearly slower efficiency cluster left out. */
    fun performanceCores(maxFrequencies: List<Pair<Int, Long>>): List<Int> {
        val ranked = maxFrequencies.sortedWith(compareByDescending<Pair<Int, Long>> { it.second }.thenBy { it.first })
        val maxFreq = ranked.first().second
        val minFreq = ranked.last().second
        if (minFreq * 5 < maxFreq * 4) {
            val fast = ranked.filter { it.second > minFreq }.map { it.first }
            if (fast.size >= 2) return fast
        }
        return ranked.map { it.first }
    }
}
