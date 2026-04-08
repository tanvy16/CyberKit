# CyberKit UI — single image: Vite build + Flask API + static SPA
# docker build -t cyberkit-ui .
# docker run --rm -p 8080:8080 cyberkit-ui

FROM node:20-alpine AS frontend
WORKDIR /fe
COPY frontend/package.json frontend/package-lock.json ./
RUN npm ci
COPY frontend/ ./
RUN npm run build

FROM python:3.12-slim AS runtime
WORKDIR /app
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1
ENV CYBERKIT_STATIC=/app/static
ENV CORS_ORIGINS=*
ENV FLASK_DEBUG=0

COPY backend/requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY backend/ ./
COPY --from=frontend /fe/dist ./static

EXPOSE 8080
CMD ["gunicorn", "-w", "2", "-b", "0.0.0.0:8080", "wsgi:app"]
