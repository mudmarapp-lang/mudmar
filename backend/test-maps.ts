import { isWithinSaudiBounds } from './src/lib/parseGoogleMapsUrl.js';
import { resolveGoogleMapsUrl } from './src/lib/resolveGoogleMapsUrl.js';

const urls = [
  'https://maps.app.goo.gl/CNkge4AveSe2FMMR9'
];

async function main() {
  for (const url of urls) {
    const parsed = await resolveGoogleMapsUrl(url);
    if (parsed) {
      console.log(`URL: ${url}`);
      console.log(`Parsed: lat=${parsed.lat}, lng=${parsed.lng}`);
      console.log(`Within Saudi: ${isWithinSaudiBounds(parsed.lat, parsed.lng)}\n`);
    } else {
      console.log(`URL: ${url}`);
      console.log('Parsed: null\n');
    }
  }
}
main();
