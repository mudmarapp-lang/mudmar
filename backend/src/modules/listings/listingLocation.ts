import type { AppLang } from '../../lib/i18n.types.js';
import { translate } from '../../lib/i18n.js';
import { httpError } from '../../middleware/errorHandler.js';
import { isWithinSaudiBounds, parseGoogleMapsUrl } from '../../lib/parseGoogleMapsUrl.js';
import { resolveGoogleMapsUrl } from '../../lib/resolveGoogleMapsUrl.js';

export type ListingLocationInput = {
  address: { ar: string; en: string };
  city: { ar: string; en: string };
  district: { ar: string; en: string };
  googleMapsUrl?: string;
  coordinates?: {
    type: 'Point';
    coordinates: [number, number];
  };
};

export type NormalizedListingLocation = ListingLocationInput & {
  coordinates: {
    type: 'Point';
    coordinates: [number, number];
  };
};

export async function normalizeListingLocation(
  lang: AppLang,
  location: ListingLocationInput,
): Promise<NormalizedListingLocation> {
  let finalLat: number | undefined;
  let finalLng: number | undefined;
  let finalUrl = location.googleMapsUrl?.trim();

  if (
    location.coordinates &&
    location.coordinates.type === 'Point' &&
    Array.isArray(location.coordinates.coordinates) &&
    location.coordinates.coordinates.length === 2
  ) {
    finalLng = location.coordinates.coordinates[0];
    finalLat = location.coordinates.coordinates[1];
  }

  if ((finalLat === undefined || finalLng === undefined) && finalUrl) {
    let parsed = parseGoogleMapsUrl(finalUrl);
    if (!parsed) {
      parsed = await resolveGoogleMapsUrl(finalUrl);
    }
    if (!parsed) {
      throw httpError(400, translate(lang, 'invalidGoogleMapsUrl'));
    }
    finalLat = parsed.lat;
    finalLng = parsed.lng;
    finalUrl = parsed.normalizedUrl;
  }

  if (finalLat === undefined || finalLng === undefined) {
    throw httpError(400, translate(lang, 'invalidGoogleMapsUrl'));
  }

  if (!isWithinSaudiBounds(finalLat, finalLng)) {
    if (isWithinSaudiBounds(finalLng, finalLat)) {
      const tempLat = finalLat;
      finalLat = finalLng;
      finalLng = tempLat;
    } else {
      throw httpError(400, translate(lang, 'locationOutOfBounds'));
    }
  }

  return {
    address: location.address,
    city: location.city,
    district: location.district,
    googleMapsUrl: finalUrl,
    coordinates: {
      type: 'Point',
      coordinates: [finalLng, finalLat],
    },
  };
}
