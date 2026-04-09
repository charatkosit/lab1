# Use official Python image as base
FROM python:3.10-slim

# Set environment variables
ENV PYTHONDONTWRITEBYTECODE=1
ENV PYTHONUNBUFFERED=1
ENV DJANGO_SETTINGS_MODULE=dashboard_project.settings

# Set work directory
WORKDIR /app

# Install system dependencies
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        gcc \
        libpq-dev \
        python3-dev \
        curl \
    && rm -rf /var/lib/apt/lists/*

# Install Python dependencies
COPY requirements.txt .
RUN pip install --upgrade pip && pip install -r requirements.txt

# Copy project files
COPY . .

# Create static directory
RUN mkdir -p static

# Collect static files (will be run as part of entrypoint)
# Create entrypoint script
RUN echo '#!/bin/bash\n\
set -e\n\
\n\
# Wait for database if needed (uncomment if using Postgres)\n\
# echo "Waiting for database..."\n\
# while ! nc -z \$DB_HOST \$DB_PORT; do\n\
#   sleep 0.1\n\
# done\n\
# echo "Database started"\n\
\n\
# Apply database migrations\n\
python manage.py migrate --noinput\n\
\n\
# Collect static files\n\
python manage.py collectstatic --noinput --clear\n\
\n\
# Create superuser if not exists (uncomment for production)\n\
# echo "from django.contrib.auth import get_user_model; User = get_user_model(); User.objects.filter(username=\"admin\").exists() or User.objects.create_superuser(\"admin\", \"admin@example.com\", \"admin123\")" | python manage.py shell\n\
\n\
# Start Gunicorn\n\
exec gunicorn dashboard_project.wsgi:application --bind 0.0.0.0:8000 --workers 3' > /app/entrypoint.sh

# Make entrypoint executable
RUN chmod +x /app/entrypoint.sh

# Expose port
EXPOSE 8000

# Run entrypoint
ENTRYPOINT ["/app/entrypoint.sh"]