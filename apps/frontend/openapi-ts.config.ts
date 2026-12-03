import { defineConfig } from "@hey-api/openapi-ts";
import { loadEnv } from "vite";

// Generates the typed API client from the running backend's OpenAPI schema.
// Start the backend first (e.g. the dev stack), then run `pnpm gen:api`.
const { BACKEND_URL } = loadEnv("development", process.cwd(), "");
if (!BACKEND_URL) throw new Error("BACKEND_URL is not set, see .env.example.");

// Fetched here rather than passed as a URL, so the generated code doesn't
// depend on where the backend runs.
const response = await fetch(`${BACKEND_URL}/openapi.json`);
if (!response.ok) throw new Error(`Fetching the schema: ${response.status}`);

export default defineConfig({
  input: await response.json(),
  output: "app/api/generated",
  plugins: [
    // The base URL is set at runtime in app/api/index.ts.
    { name: "@hey-api/client-fetch", baseUrl: false, throwOnError: true },
    "@hey-api/sdk",
  ],
});
