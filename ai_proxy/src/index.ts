// Cloudflare Worker that turns a text and/or photo description of a meal into
// structured nutrition estimates. The app only ever talks to this Worker, so
// the model provider (currently Gemini) can be swapped without an app update.

interface RateLimiter {
  limit(options: { key: string }): Promise<{ success: boolean }>;
}

export interface Env {
  GEMINI_API_KEY: string;
  APP_KEY: string;
  GEMINI_MODEL: string;
  RATE_LIMITER?: RateLimiter;
}

const MEAL_TYPES = ["breakfast", "lunch", "dinner", "snack", "extra"] as const;
type MealType = (typeof MEAL_TYPES)[number];

const MAX_TEXT_CHARS = 1000;
const MAX_IMAGE_BASE64_CHARS = 2_800_000; // ≈ 2 MB of binary image data
const ALLOWED_IMAGE_MIME = new Set([
  "image/jpeg",
  "image/png",
  "image/webp",
  "image/heic",
  "image/heif",
]);
const MAX_ITEMS = 20;

type Mode = "single" | "group";

interface AnalyzeRequest {
  text: string;
  imageBase64: string | null;
  imageMime: string;
  locale: string;
  localTime: string;
  mode: Mode;
}

interface FoodItem {
  name: string;
  calories: number;
  protein: number;
  carbs: number;
  fat: number;
  quantity: number;
}

interface AnalyzeResponse {
  isFood: boolean;
  name: string;
  mealType: MealType | null;
  items: FoodItem[];
}

const SYSTEM_PROMPT = `You are the nutrition estimation engine of a calorie tracking app. The user describes what they ate with text, a photo, or both. Estimate the nutrition values.

Rules:
- Identify each distinct food or drink. Use typical portion sizes unless the user states an amount (grams, pieces, "half portion", etc.). An amount stated by the user always wins over what the photo suggests.
- You know regional dishes well, including Turkish cuisine (e.g. menemen, mercimek çorbası, lahmacun, simit, pilav, ayran, börek).
- For each item return calories (kcal) and protein, carbs, fat (grams) for ONE serving or unit, and quantity = how many such servings/units were eaten. Example: "2 eggs" -> the values of one egg with quantity 2.
- Only include near-zero items such as water, plain tea or black coffee if the user explicitly mentions them.
- mealType is one of breakfast, lunch, dinner, snack, extra. Infer it from the foods; if that is ambiguous, use the user's local time.
- name is a short natural name for the whole meal; item names are short. Write every name in the user's language.
- Mode "single": return exactly one item that represents everything combined, with quantity 1. Mode "group": return one item per distinct food.
- If the input contains no food or drink, set isFood to false and return an empty items list.`;

const RESPONSE_SCHEMA = {
  type: "OBJECT",
  properties: {
    isFood: { type: "BOOLEAN" },
    name: { type: "STRING" },
    mealType: { type: "STRING", enum: [...MEAL_TYPES] },
    items: {
      type: "ARRAY",
      items: {
        type: "OBJECT",
        properties: {
          name: { type: "STRING" },
          calories: { type: "NUMBER" },
          protein: { type: "NUMBER" },
          carbs: { type: "NUMBER" },
          fat: { type: "NUMBER" },
          quantity: { type: "NUMBER" },
        },
        required: ["name", "calories", "protein", "carbs", "fat", "quantity"],
      },
    },
  },
  required: ["isFood", "name", "mealType", "items"],
};

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "content-type": "application/json; charset=utf-8" },
  });
}

function parseRequest(raw: unknown): AnalyzeRequest | string {
  if (typeof raw !== "object" || raw === null) return "body must be an object";
  const r = raw as Record<string, unknown>;

  const text = typeof r.text === "string" ? r.text.trim() : "";
  if (text.length > MAX_TEXT_CHARS) return "text too long";

  let imageBase64: string | null = null;
  let imageMime = "image/jpeg";
  if (typeof r.imageBase64 === "string" && r.imageBase64.length > 0) {
    if (r.imageBase64.length > MAX_IMAGE_BASE64_CHARS) return "image too large";
    imageBase64 = r.imageBase64;
    if (typeof r.imageMime === "string") imageMime = r.imageMime.toLowerCase();
    if (!ALLOWED_IMAGE_MIME.has(imageMime)) return "unsupported image type";
  }

  if (!text && !imageBase64) return "text or image is required";

  const locale =
    typeof r.locale === "string" && /^[a-zA-Z-]{2,10}$/.test(r.locale)
      ? r.locale
      : "en";
  const localTime =
    typeof r.localTime === "string" && /^\d{2}:\d{2}$/.test(r.localTime)
      ? r.localTime
      : "unknown";
  const mode: Mode = r.mode === "group" ? "group" : "single";

  return { text, imageBase64, imageMime, locale, localTime, mode };
}

function buildGeminiBody(req: AnalyzeRequest): unknown {
  const userText = [
    `Mode: ${req.mode}`,
    `User language: ${req.locale}`,
    `User local time: ${req.localTime}`,
    req.text
      ? `User description: ${req.text}`
      : "No description given; use the photo.",
  ].join("\n");

  const parts: unknown[] = [];
  if (req.imageBase64) {
    parts.push({ inlineData: { mimeType: req.imageMime, data: req.imageBase64 } });
  }
  parts.push({ text: userText });

  return {
    systemInstruction: { parts: [{ text: SYSTEM_PROMPT }] },
    contents: [{ role: "user", parts }],
    generationConfig: {
      responseMimeType: "application/json",
      responseSchema: RESPONSE_SCHEMA,
    },
  };
}

function num(v: unknown, max: number): number {
  const n = typeof v === "number" ? v : Number(v);
  if (!Number.isFinite(n) || n < 0) return 0;
  return Math.round(Math.min(n, max) * 10) / 10;
}

// Serving multiplier: 2 decimals (0.25 must survive). A tiny positive amount
// stays at the smallest step instead of rounding to 0 and becoming 1.
function quantity(v: unknown): number {
  const n = typeof v === "number" ? v : Number(v);
  if (!Number.isFinite(n) || n <= 0) return 1;
  return Math.max(0.01, Math.round(Math.min(n, 100) * 100) / 100);
}

function str(v: unknown, maxLen: number): string {
  return typeof v === "string" ? v.trim().slice(0, maxLen) : "";
}

function normalize(raw: unknown, mode: Mode): AnalyzeResponse {
  const r = (typeof raw === "object" && raw !== null ? raw : {}) as Record<
    string,
    unknown
  >;
  let items: FoodItem[] = (Array.isArray(r.items) ? r.items : [])
    .slice(0, MAX_ITEMS)
    .map((it) => {
      const i = (typeof it === "object" && it !== null ? it : {}) as Record<
        string,
        unknown
      >;
      return {
        name: str(i.name, 80),
        calories: num(i.calories, 5000),
        protein: num(i.protein, 500),
        carbs: num(i.carbs, 500),
        fat: num(i.fat, 500),
        quantity: quantity(i.quantity),
      };
    })
    .filter((i) => i.name.length > 0);

  const name = str(r.name, 80) || items[0]?.name || "";

  // The prompt asks for one combined item in single mode, but enforce it so
  // the app can always rely on the shape.
  if (mode === "single" && items.length > 1) {
    const sum = (f: (i: FoodItem) => number) =>
      Math.round(items.reduce((s, i) => s + f(i) * i.quantity, 0) * 10) / 10;
    items = [
      {
        name,
        calories: sum((i) => i.calories),
        protein: sum((i) => i.protein),
        carbs: sum((i) => i.carbs),
        fat: sum((i) => i.fat),
        quantity: 1,
      },
    ];
  }

  const mealType = MEAL_TYPES.includes(r.mealType as MealType)
    ? (r.mealType as MealType)
    : null;

  return {
    isFood: r.isFood !== false && items.length > 0,
    name,
    mealType,
    items,
  };
}

async function handleAnalyze(request: Request, env: Env): Promise<Response> {
  if (!env.APP_KEY || request.headers.get("x-app-key") !== env.APP_KEY) {
    return json({ error: "unauthorized" }, 401);
  }

  if (env.RATE_LIMITER) {
    const ip = request.headers.get("cf-connecting-ip") ?? "unknown";
    const { success } = await env.RATE_LIMITER.limit({ key: ip });
    if (!success) return json({ error: "rate_limited" }, 429);
  }

  let raw: unknown;
  try {
    raw = await request.json();
  } catch {
    return json({ error: "invalid_json" }, 400);
  }
  const parsed = parseRequest(raw);
  if (typeof parsed === "string") return json({ error: parsed }, 400);

  const upstream = await fetch(
    `https://generativelanguage.googleapis.com/v1beta/models/${env.GEMINI_MODEL}:generateContent`,
    {
      method: "POST",
      headers: {
        "content-type": "application/json",
        "x-goog-api-key": env.GEMINI_API_KEY,
      },
      body: JSON.stringify(buildGeminiBody(parsed)),
    },
  );

  if (upstream.status === 429) return json({ error: "rate_limited" }, 429);
  if (!upstream.ok) {
    console.error("gemini error", upstream.status, await upstream.text());
    return json({ error: "upstream_error" }, 502);
  }

  const data = (await upstream.json()) as {
    promptFeedback?: { blockReason?: string };
    candidates?: { content?: { parts?: { text?: string }[] } }[];
  };

  if (data.promptFeedback?.blockReason) {
    return json(normalize({ isFood: false }, parsed.mode));
  }

  const text = (data.candidates?.[0]?.content?.parts ?? [])
    .map((p) => p.text ?? "")
    .join("");
  if (!text) return json({ error: "upstream_empty" }, 502);

  let modelOutput: unknown;
  try {
    modelOutput = JSON.parse(text);
  } catch {
    console.error("gemini returned non-JSON", text.slice(0, 500));
    return json({ error: "upstream_invalid" }, 502);
  }

  return json(normalize(modelOutput, parsed.mode));
}

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    const url = new URL(request.url);
    if (url.pathname !== "/analyze") return json({ error: "not_found" }, 404);
    if (request.method !== "POST") {
      return json({ error: "method_not_allowed" }, 405);
    }
    try {
      return await handleAnalyze(request, env);
    } catch (e) {
      console.error("unhandled", e);
      return json({ error: "internal_error" }, 500);
    }
  },
};
