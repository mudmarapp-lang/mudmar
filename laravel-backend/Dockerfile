FROM php:8.4-fpm-alpine AS app
RUN apk add --no-cache icu-dev libpq-dev libzip-dev oniguruma-dev freetype-dev libjpeg-turbo-dev libpng-dev \
    && docker-php-ext-configure gd --with-freetype --with-jpeg \
    && docker-php-ext-install -j$(nproc) pdo_pgsql intl mbstring zip bcmath pcntl gd opcache
COPY --from=composer:2 /usr/bin/composer /usr/bin/composer
ENV TZ=Asia/Riyadh
RUN printf 'date.timezone=Asia/Riyadh\n' > /usr/local/etc/php/conf.d/timezone.ini
WORKDIR /var/www/html
COPY composer.json composer.lock ./
RUN composer install --no-dev --prefer-dist --no-interaction --no-scripts --no-autoloader
COPY . .
RUN composer dump-autoload --optimize --no-dev --no-scripts \
    && php artisan package:discover --ansi \
    && php artisan filament:assets \
    && chown -R www-data:www-data storage bootstrap/cache
USER www-data
EXPOSE 9000
CMD ["php-fpm"]

FROM nginx:1.28-alpine AS web
COPY docker/nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=app /var/www/html/public /var/www/html/public
EXPOSE 80
