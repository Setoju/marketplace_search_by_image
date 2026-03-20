# Ecommerce Image Recommendation (Rails)

Simple Rails app that accepts an uploaded image, generates short search queries from the image using a vision API, scrapes marketplace results, and shows product recommendations.

## Stack

- Ruby 3.4.1
- Rails 8.0.4
- PostgreSQL
- Active Storage (temporary upload blob handling)
- Solid Queue / Solid Cache / Solid Cable
- Faraday + Nokogiri for provider and marketplace calls

## What It Does

1. User uploads an image on `/`.
2. App validates upload and creates an `ImageSearchRequest`.
3. Image is sent to a vision endpoint to generate 5 short marketplace queries.
4. App scrapes marketplaces (currently `prom.ua` and `olx.ua`).
5. Candidates are ranked/saved and rendered in the UI.
6. Outbound clicks are tracked via `POST /outbound_clicks`.

## Requirements

- Ruby 3.4.1
- PostgreSQL running locally or remotely
- Bundler
- Internet access for external APIs/scraping

## Environment Variables

Create a `.env` in project root (the app uses `dotenv-rails`):

```env
# Database (used by config/database.yml)
DATABASE_USERNAME=postgres
DATABASE_PASSWORD=postgres

# Vision provider
IMAGE_DESCRIPTION_API_URL=https://your-provider.example.com
IMAGE_DESCRIPTION_API_KEY=your_api_key
IMAGE_DESCRIPTION_MODEL=gpt-4o-mini

# Optional marketplace tuning
PROM_UA_BASE_URL=https://prom.ua
PROM_UA_MARKETPLACE_NAME=prom.ua
OLX_UA_BASE_URL=https://www.olx.ua/uk/
OLX_UA_MARKETPLACE_NAME=olx.ua
```

Notes:
- `IMAGE_DESCRIPTION_API_URL` is required.
- `IMAGE_DESCRIPTION_API_KEY` is optional, depending on your provider.

## Quick Start (Local)

```bash
bundle install
bin/rails db:prepare
bin/dev
```

Open: `http://localhost:3000`

Alternative one-step setup:

```bash
bin/setup
```

## Main Routes

- `GET /` -> upload/search page
- `POST /image_searches` -> process uploaded image
- `POST /outbound_clicks` -> store outbound click events
- `GET /up` -> health check

## Testing

Run all tests:

```bash
bin/rails test
```

Run a specific file:

```bash
bin/rails test test/models/image_search_request_test.rb
```

## Jobs and Data Retention

- Cleanup job: `PurgeImageSearchMetadataJob`
- In production, recurring tasks are configured in `config/recurring.yml`:
	- clear finished Solid Queue jobs hourly
	- purge old image search metadata daily at 2am

## Security/Abuse Control

- `rack-attack` is included for request throttling/protection patterns.

## Production / Docker

The repository includes a production Dockerfile and Kamal deployment config.

Build image:

```bash
docker build -t ecommerce_recomendation .
```

Run container:

```bash
docker run -d -p 80:80 -e RAILS_MASTER_KEY=your_master_key --name ecommerce_recomendation ecommerce_recomendation
```

## Troubleshooting

- 400 response on search:
	- usually invalid image upload or missing params.
- 502-like search failure message in UI:
	- usually vision provider or marketplace request failure.
- Empty results:
	- provider returned weak queries, marketplaces blocked, or no matching listings.
