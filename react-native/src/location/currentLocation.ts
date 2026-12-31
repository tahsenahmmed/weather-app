import * as Location from 'expo-location';

export type WeatherLocation = {
  latitude: number;
  longitude: number;
  label: string;
};

export type LocationResolution = {
  location: WeatherLocation;
  status: 'granted' | 'denied' | 'unavailable';
  message: string | null;
};

export const DEFAULT_LOCATION: WeatherLocation = {
  latitude: 23.8103,
  longitude: 90.4125,
  label: 'Dhaka',
};

export async function resolveCurrentLocation(): Promise<LocationResolution> {
  try {
    const permission = await Location.requestForegroundPermissionsAsync();
    if (!permission.granted) {
      return {
        location: DEFAULT_LOCATION,
        status: 'denied',
        message: 'Location permission is off. Showing Dhaka until you enable location access.',
      };
    }

    try {
      const lastKnown = await Location.getLastKnownPositionAsync();
      const position = lastKnown ?? await Location.getCurrentPositionAsync({
        accuracy: Location.Accuracy.Balanced,
      });
      const { latitude, longitude } = position.coords;
      let label = 'Current location';
      try {
        const places = await Location.reverseGeocodeAsync({ latitude, longitude });
        const place = places[0];
        label = place?.city || place?.district || place?.subregion || place?.region || label;
      } catch {
        // Reverse geocoding is optional; coordinates still provide a valid forecast.
      }
      return { location: { latitude, longitude, label }, status: 'granted', message: null };
    } catch {
      return {
        location: DEFAULT_LOCATION,
        status: 'unavailable',
        message: 'Your location could not be detected. Showing Dhaka; check that device location services are enabled.',
      };
    }
  } catch {
    return {
      location: DEFAULT_LOCATION,
      status: 'unavailable',
      message: 'Location is temporarily unavailable. Showing Dhaka instead.',
    };
  }
}
