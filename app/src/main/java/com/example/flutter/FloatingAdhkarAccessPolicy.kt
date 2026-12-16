package com.example.flutter

internal object FloatingAdhkarAccessPolicy {
    const val MAX_STYLES = 30
    const val MAX_FREE_STYLES = 8

    fun isStyleAllowed(styleId: Int, isPlusActive: Boolean): Boolean =
        styleId in 1..MAX_STYLES && (isPlusActive || styleId <= MAX_FREE_STYLES)
}
