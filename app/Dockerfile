# Imagen para Render (y para docker compose). El codigo se COPIA a la imagen: Render no monta carpetas.
FROM php:8.2-apache
RUN apt-get update && apt-get install -y libpq-dev && docker-php-ext-install pdo pdo_pgsql \
    && rm -rf /var/lib/apt/lists/*
COPY web/ /var/www/html/
# Render entrega el puerto en $PORT (10000 por omision); en local se usa el 80.
CMD ["sh", "-c", "sed -i \"s/Listen 80/Listen ${PORT:-80}/; s/<VirtualHost \\*:80>/<VirtualHost *:${PORT:-80}>/\" /etc/apache2/ports.conf /etc/apache2/sites-available/000-default.conf && exec apache2-foreground"]
