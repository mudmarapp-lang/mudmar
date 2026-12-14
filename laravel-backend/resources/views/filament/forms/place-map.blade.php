@php
    $statePath = $getStatePath();
@endphp

<div
    wire:ignore
    x-data="{
        latitude: $wire.entangle(@js($statePath . '.latitude')),
        longitude: $wire.entangle(@js($statePath . '.longitude')),
        status: @js(__('place-map.loading')),
        observer: null,
        cleanupMap: null,
        applyPlaceAddress(place) {
            const components = place.addressComponents ?? [];
            const component = (...types) => {
                for (const type of types) {
                    const match = components.find((item) => item.types.includes(type));
                    if (match?.longText) return match.longText;
                }
                return '';
            };
            $wire.$set(@js($statePath . '.city'), component('locality', 'postal_town', 'administrative_area_level_2'), false);
            $wire.$set(@js($statePath . '.district'), component('sublocality_level_1', 'sublocality', 'neighborhood'), false);
            $wire.$set(@js($statePath . '.address'), place.formattedAddress ?? '', false);
        },
        init() {
            this.observer = new IntersectionObserver((entries) => {
                if (entries.some((entry) => entry.isIntersecting)) {
                    this.observer.disconnect();
                    this.loadMap();
                }
            });
            this.observer.observe(this.$refs.map);
        },
        async loadMap() {
            const key = @js(config('services.google_maps.browser_key'));
            if (!key) {
                this.status = @js(__('place-map.missing_key'));
                return;
            }

            try {
                if (!window.google?.maps?.importLibrary) {
                    if (!window.mudmarGoogleMapsLoader) {
                        window.mudmarGoogleMapsLoader = new Promise((resolve, reject) => {
                            const script = document.createElement('script');
                            window.mudmarGoogleMapsReady = resolve;
                            const params = new URLSearchParams({
                                key,
                                v: 'weekly',
                                loading: 'async',
                                callback: 'mudmarGoogleMapsReady',
                                language: 'ar',
                                region: 'SA',
                            });
                            script.src = 'https://maps.googleapis.com/maps/api/js?' + params;
                            script.onerror = reject;
                            document.head.appendChild(script);
                            setTimeout(() => reject(new Error('Map loading timed out')), 20000);
                        });
                    }
                    await window.mudmarGoogleMapsLoader;
                }

                const [{ Map }, { AdvancedMarkerElement }, { PlaceAutocompleteElement }] = await Promise.all([
                    google.maps.importLibrary('maps'),
                    google.maps.importLibrary('marker'),
                    google.maps.importLibrary('places'),
                ]);
                if (!this.$el.isConnected) return;

                const hasLocation = this.latitude !== null && this.latitude !== ''
                    && this.longitude !== null && this.longitude !== ''
                    && Number.isFinite(Number(this.latitude)) && Number.isFinite(Number(this.longitude));
                const center = hasLocation
                    ? { lat: Number(this.latitude), lng: Number(this.longitude) }
                    : { lat: 24.7136, lng: 46.6753 };
                const map = new Map(this.$refs.map, {
                    center,
                    zoom: hasLocation ? 16 : 11,
                    mapId: @js(config('services.google_maps.map_id')),
                    streetViewControl: false,
                    mapTypeControl: false,
                });
                const marker = new AdvancedMarkerElement({
                    map,
                    position: hasLocation ? center : null,
                    gmpDraggable: true,
                    title: @js(__('place-map.label')),
                });
                const selectPosition = (position) => {
                    const lat = typeof position.lat === 'function' ? position.lat() : position.lat;
                    const lng = typeof position.lng === 'function' ? position.lng() : position.lng;
                    this.latitude = Number(lat.toFixed(7));
                    this.longitude = Number(lng.toFixed(7));
                    marker.position = { lat: this.latitude, lng: this.longitude };
                };
                map.addListener('click', (event) => {
                    if (event.latLng) selectPosition(event.latLng);
                });
                marker.addListener('dragend', () => selectPosition(marker.position));

                const search = new PlaceAutocompleteElement();
                search.setAttribute('aria-label', @js(__('place-map.search')));
                search.style.width = '100%';
                search.locationBias = map.getBounds() ?? { center, radius: 50000 };
                this.$refs.search.appendChild(search);
                const updateBias = map.addListener('idle', () => { search.locationBias = map.getBounds(); });
                search.addEventListener('gmp-error', () => { this.status = @js(__('place-map.unavailable')); });
                let selection = 0;
                search.addEventListener('gmp-select', async ({ placePrediction }) => {
                    const request = ++selection;
                    try {
                        const place = placePrediction.toPlace();
                        place.requestedLanguage = 'ar';
                        place.requestedRegion = 'sa';
                        await place.fetchFields({ fields: ['location', 'addressComponents', 'formattedAddress'] });
                        if (request !== selection || !this.$el.isConnected) return;
                        if (!place.location) throw new Error('No location');
                        selectPosition(place.location);
                        this.applyPlaceAddress(place);
                        map.panTo(place.location);
                        map.setZoom(16);
                        this.status = '';
                    } catch {
                        this.status = @js(__('place-map.unavailable'));
                    }
                });
                this.cleanupMap = () => {
                    selection++;
                    updateBias.remove();
                    google.maps.event.clearInstanceListeners(map);
                    google.maps.event.clearInstanceListeners(marker);
                    marker.map = null;
                    search.remove();
                };
                this.status = '';
            } catch {
                this.status = @js(__('place-map.unavailable'));
            }
        },
        destroy() {
            this.observer?.disconnect();
            this.cleanupMap?.();
        },
    }"
    class="space-y-3"
>
    <p class="text-sm font-medium">{{ __('place-map.label') }}</p>
    <p class="text-sm text-gray-500">{{ __('place-map.hint') }}</p>
    <div x-ref="search" @keydown.enter.prevent></div>
    <p role="status" x-text="status" x-show="status" class="text-sm text-gray-500"></p>
    <div x-ref="map" role="region" aria-label="{{ __('place-map.label') }}" style="height: 360px; width: 100%; border-radius: 12px; overflow: hidden;"></div>
    <p x-show="latitude !== null && latitude !== '' && longitude !== null && longitude !== ''" class="text-sm text-gray-500">
        {{ __('place-map.selected') }}: <span dir="ltr" x-text="latitude + ', ' + longitude"></span>
    </p>
</div>
