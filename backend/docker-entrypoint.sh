#!/usr/bin/env bash
set -e

PORT="${PORT:-10000}"

# Bind Apache dynamically to Render's assigned PORT
sed -i "s/Listen 80/Listen ${PORT}/g" /etc/apache2/ports.conf
sed -i "s/:80/:${PORT}/g" /etc/apache2/sites-available/000-default.conf

# Refresh Laravel caches cleanly using runtime environment variables
php artisan config:clear
php artisan route:clear
php artisan config:cache
php artisan route:cache

exec apache2-foreground
