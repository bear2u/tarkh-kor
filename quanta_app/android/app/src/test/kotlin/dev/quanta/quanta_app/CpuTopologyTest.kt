package dev.quanta.quanta_app

import org.junit.Assert.assertEquals
import org.junit.Test

class CpuTopologyTest {
    // Snapdragon 8 Gen 3: 1x X4 3.30 GHz, 3x A720 3.15, 2x A720 2.96, 2x A520 2.27
    private val snapdragon8Gen3 = listOf(
        0 to 2_265_600L, 1 to 2_265_600L,
        2 to 2_956_800L, 3 to 2_956_800L,
        4 to 3_148_800L, 5 to 3_148_800L, 6 to 3_148_800L,
        7 to 3_302_400L,
    )

    @Test
    fun shouldExcludeEfficiencyClusterOnSnapdragon8Gen3() {
        assertEquals(listOf(7, 4, 5, 6, 2, 3), CpuTopology.performanceCores(snapdragon8Gen3))
    }

    @Test
    fun shouldKeepAllCoresWhenFrequenciesAreUniform() {
        val uniform = (0..3).map { it to 2_000_000L }
        assertEquals(listOf(0, 1, 2, 3), CpuTopology.performanceCores(uniform))
    }

}
