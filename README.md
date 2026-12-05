# West Bengal Developers Bank · Smart ATM Demo

A responsive college-project simulation with a Banker Portal (`/#/banker`) and Customer ATM Portal (`/#/atm`). It does not connect to banks or move real funds.

## Architecture

- React + Vite for the two interfaces and browser camera capture.
- Supabase Postgres for shared records when configured; Supabase Edge Functions are the intended trusted boundary for writes and card lookup. See `supabase/schema.sql`.
- Without Supabase variables, the complete workflow uses browser local storage. This makes local development easy, but data is only on that browser/device and is not cloud sync.
- Face comparison loads `@vladmandic/face-api` and model files in the browser when the customer chooses to verify. It compares face descriptors (embeddings), with a demo Euclidean-distance threshold of `0.52`. Camera matching is optional and the OTP path remains available. This is not bank-grade authentication.
- The OTP is intentionally shown in the demo screen; it is not sent by SMS.

## Run locally

1. Install Node.js 20 or newer.
2. In this folder run `npm install`, then `npm run dev`.
3. Open the URL Vite prints. Banker: `/#/banker`; customer ATM: `/#/atm`.
4. Demo banker login: `EMP-1001` / `Banker@123`.
5. Seed customer card: `4829123412345678`. Demo ATM PIN is `2468` (the ATM flow does not request a PIN; the keypad demo appears in account opening).

The seed customer is created in local mode only. To exercise the full workflow, sign in to Banker, create an account with synthetic details, then open the ATM portal in the same browser and use the generated card. For camera testing, use `localhost` or HTTPS and allow camera permission.

## Supabase setup

1. Create a free Supabase project.
2. Open SQL Editor and run `supabase/schema.sql`.
3. Copy the project URL and **publishable/anon** key into a new `.env` based on `.env.example`.
4. Restart Vite after changing `.env`.
5. Deploy Edge Functions for `create-customer`, `lookup-card`, and `transact`, with the service-role key stored only as a server-side function secret. The schema denies direct browser table access. Never put a service-role key in a `VITE_` variable.
6. For a real two-device deployment, finish server-side banker authentication/authorization and protected photo/document storage before adding customer data. The included frontend demo login is not server authentication. Keep records synthetic. Do not deploy this prototype as a real banking or identity system.

The starter includes the SQL schema and client call sites for those Edge Functions, but does not include deployable function handlers or a production authentication service. In particular, cloud account creation and cloud transaction processing require those server functions; local mode is fully functional without them. Cloud read access is intentionally not opened to anonymous browser clients.

## Data and privacy

- Use synthetic names, contact details and photos only. Do not upload real Aadhaar, PAN or other identity documents.
- The upload area records selected file names/metadata for the prototype; it does not upload files to cloud storage.
- Local demo records are kept in browser local storage. Clear site data to remove them. Cloud rows have `expires_at` set 90 days from account creation; schedule `public.expire_demo_records()` in Supabase Cron to delete them automatically.
- The demo banker credentials are fixed in `src/App.jsx` and must be replaced for any classroom customization. They are not suitable for production.

## Free hosting

Deploy the Vite project to Vercel or Netlify as a static site. Set the build command to `npm run build`, output directory to `dist`, and configure the two Supabase `VITE_` values as deployment environment variables. Add a rewrite so all paths serve `index.html` if you later replace the hash routes with path routes. Use HTTPS for camera access. Hosting providers and Supabase may change free-tier limits over time; check their current plan terms before deployment.

## Project structure

```text
src/              React application and responsive styles
supabase/schema.sql  Tables, constraints, RLS defaults and atomic transaction helper
.env.example      Client-side Supabase project settings
```
