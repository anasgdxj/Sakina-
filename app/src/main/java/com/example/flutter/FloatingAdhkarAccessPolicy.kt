package com.example.flutter

internal object FloatingAdhkarAccessPolicy {
    const val MAX_STYLES = 30

    fun isStyleAllowed(styleId: Int): Boolean = styleId in 1..MAX_STYLES
}
