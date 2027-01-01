package com.atmos.weather.data

import org.junit.Assert.assertThrows
import org.junit.Test

class GeoCoordinatesTest {
    @Test
    fun acceptsValidCoordinatesIncludingGeographicBoundaries() {
        requireValidCoordinates(0.0, 0.0)
        requireValidCoordinates(90.0, 180.0)
        requireValidCoordinates(-90.0, -180.0)
        requireValidCoordinates(23.8103, 90.4125)
    }

    @Test
    fun rejectsLatitudeOutsideValidRange() {
        assertThrows(IllegalArgumentException::class.java) {
            requireValidCoordinates(90.0001, 0.0)
        }
        assertThrows(IllegalArgumentException::class.java) {
            requireValidCoordinates(-90.0001, 0.0)
        }
    }

    @Test
    fun rejectsLongitudeOutsideValidRange() {
        assertThrows(IllegalArgumentException::class.java) {
            requireValidCoordinates(0.0, 180.0001)
        }
        assertThrows(IllegalArgumentException::class.java) {
            requireValidCoordinates(0.0, -180.0001)
        }
    }

    @Test
    fun rejectsNonFiniteCoordinates() {
        assertThrows(IllegalArgumentException::class.java) {
            requireValidCoordinates(Double.NaN, 0.0)
        }
        assertThrows(IllegalArgumentException::class.java) {
            requireValidCoordinates(0.0, Double.POSITIVE_INFINITY)
        }
        assertThrows(IllegalArgumentException::class.java) {
            requireValidCoordinates(Double.NEGATIVE_INFINITY, 0.0)
        }
    }
}
