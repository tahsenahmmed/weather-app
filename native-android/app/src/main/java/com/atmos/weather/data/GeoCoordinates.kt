package com.atmos.weather.data

/**
 * Rejects invalid coordinates before they reach the network layer.
 */
internal fun requireValidCoordinates(latitude: Double, longitude: Double) {
    require(latitude.isFinite() && latitude in -90.0..90.0) {
        "Latitude must be a finite value between -90 and 90."
    }
    require(longitude.isFinite() && longitude in -180.0..180.0) {
        "Longitude must be a finite value between -180 and 180."
    }
}
