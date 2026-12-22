# kalori-ai-proxy

Cloudflare Worker behind the app's "Fill with AI" card. The app sends text
and/or a photo to `POST /analyze`; the Worker asks Gemini for a structured
estimate and returns:

```json
{ "isFood": true, "name": "…", "mealType": "breakfast", "items": [
  { "name": "…", "calories": 78, "protein": 6.3, "carbs": 0.6, "fat": 5.3, "quantity": 2 }
] }
```

Values are per serving; `quantity` is the serving multiplier.

## Setup

1. Get a Gemini API key at https://aistudio.google.com/apikey (free tier).
2. Pick any long random string as `APP_KEY` (the app sends it as `X-App-Key`).
3. Install and run locally:

   ```sh
   cd ai_proxy
   npm install
   printf 'GEMINI_API_KEY=...\nAPP_KEY=...\n' > .dev.vars
   npx wrangler dev --ip 0.0.0.0   # reachable from a phone on the same Wi-Fi
   ```

4. Deploy:

   ```sh
   npx wrangler login
   npx wrangler secret put GEMINI_API_KEY
   npx wrangler secret put APP_KEY
   npx wrangler deploy
   ```

5. Run the app pointing at it:

   ```sh
   flutter run --dart-define=AI_PROXY_URL=https://kalori-ai-proxy.<you>.workers.dev --dart-define=AI_APP_KEY=...
   ```

   Without `AI_PROXY_URL` the AI card is hidden.

## Notes

- Free-tier Gemini quota is per API key, so it is shared by every user of the
  app, and Google may use free-tier inputs to improve its products. Switch to a
  paid tier (or another provider, only this Worker changes) before publishing.
- The `X-App-Key` can be extracted from the app binary; the per-IP rate limit
  is the real abuse guard. Add real user auth before a public release.
