package com.example.flutter

/**
 * Keeps focus mode from overwriting notification-filter changes made by the user
 * outside Sakeenah while the feature is active.
 */
internal object KhushuDndPolicy {
    fun shouldCaptureBaseline(
        wasEnabled: Boolean,
        currentFilter: Int,
        managedFilter: Int
    ): Boolean = !wasEnabled || currentFilter != managedFilter

    fun shouldRestorePreviousFilter(
        currentFilter: Int,
        managedFilter: Int
    ): Boolean = currentFilter == managedFilter
}
