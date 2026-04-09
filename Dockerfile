# Use official Python image as base
FROM python:3.10-slim

# Set environment variables
ENV PYTHONDONTWRITEBYTECODE=1
ENV PYTHONUNBUFFERED=1
ENV DJANGO_SETTINGS_MODULE=dashboard_project.settings

# Set work directory
WORKDIR /app

# Install system dependencies (SQLite requires sqlite3 library)
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        sqlite3 \
        curl \
    && rm -rf /var/lib/apt/lists/*

# Install Python dependencies
COPY requirements.txt .
RUN pip install --upgrade pip && pip install -r requirements.txt

# Copy project files
COPY . .

# Create directory for SQLite database
RUN mkdir -p /data

# Create entrypoint script สำหรับ SQLite
RUN echo '#!/bin/bash\n\
set -e\n\
\n\
# Check if database exists, if not create it\n\
if [ ! -f "/data/db.sqlite3" ]; then\n\
    echo "Creating new SQLite database..."\n\
    touch /data/db.sqlite3\n\
    chmod 666 /data/db.sqlite3\n\
fi\n\
\n\
# Apply database migrations\n\
python manage.py migrate --noinput\n\
\n\
# Collect static files\n\
python manage.py collectstatic --noinput --clear\n\
\n\
# Create superuser if not exists (optional)\n\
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