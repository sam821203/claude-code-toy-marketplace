# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project overview

A toy marketplace web app (Vite + React + TypeScript + shadcn/ui, backed by Supabase). Users list toys for sale, browse/search listings, save favorites, and message sellers via a per-product conversation thread with read receipts and online presence.

## Commands

```bash
npm run dev        # start Vite dev server (port 8080)
npm run build       # production build
npm run build:dev   # build in development mode
npm run lint         # eslint .
npm run preview      # preview production build
```

There is no test suite configured in this repo.

### Supabase (local development)

```bash
supabase login
supabase start                 # local API at http://127.0.0.1:54321, studio at http://localhost:54323
supabase db reset              # re-applies all migrations in supabase/migrations/ + supabase/seed.sql
```

Adding a new migration:
```bash
supabase migration new xxxxx_table   # then edit the generated SQL under supabase/migrations/
supabase db reset
```

Deploying to the remote project:
```bash
supabase login
SUPABASE_PROJECT_REF=XXXXX
supabase link --debug --project-ref $SUPABASE_PROJECT_REF
supabase db push
```

The frontend Supabase client (`src/integrations/supabase/client.ts`) auto-switches between the local instance and the production URL based on `window.location.hostname`, so `npm run dev` against a locally running `supabase start` works without config changes.

## Architecture

### Data flow: RPC-first, not direct table queries

The database uses RLS (row-level security) on every table. Directly querying/joining tables from the client frequently trips RLS and returns empty results instead of an error. Because of this, almost all data access goes through **Postgres RPC functions** defined in `supabase/migrations/00000000_consolidated_migration.sql` (e.g. `get_public_products`, `get_public_product_detail`, `get_user_saved_products`, `get_user_conversations`, `get_conversation_details`, `get_conversation_messages_with_read_status`, `create_conversation`, `mark_message_read`, `mark_conversation_read`).

**When adding a feature that reads/joins data, first check whether an existing RPC covers it. If not, add a new `SECURITY DEFINER` SQL function in a new migration rather than composing client-side joins.** Hooks call these via `supabase.rpc('fn_name', { ...params })` — see `src/hooks/usePublicProducts.tsx` for the pattern.

### Schema (see the consolidated migration for full detail)

- `profiles` — one row per auth user (auto-created via `handle_new_user` trigger on `auth.users` insert)
- `products` / `product_images` — listings and their photos (photos stored in the `product-images` storage bucket, with per-user folder policies)
- `conversations` / `participants` / `messages` — one conversation per (product, buyer); participants are auto-added via `add_participants_on_conversation` trigger, and `bump_conversation_on_message` updates conversation ordering on new messages
- `message_status` — per-user read receipts for messages
- `saved_products` — user's favorited/bookmarked listings

New migrations should be added as new timestamped files in `supabase/migrations/`, not by editing the consolidated migration.

### Frontend structure

- `src/App.tsx` — all routes are declared here (React Router). Add new routes above the catch-all `*` route.
- `src/pages/` — one component per route
- `src/components/` — shared components; `src/components/ui/` is the shadcn/ui primitive library (generally treat as vendor code, not hand-edited business logic)
- `src/hooks/` — data-fetching hooks, one per resource, each wrapping one or more RPC calls (`useAuth`, `usePublicProducts`, `useUserProducts`, `useSavedProducts`, `useUserSavedProducts`, `useUnreadMessagesCount`)
- `src/contexts/PresenceProvider.tsx` — tracks which users are online via a Supabase Realtime presence channel (`global-presence`); wraps the whole app in `App.tsx`
- `src/integrations/supabase/` — `client.ts` (client init, env-aware URL) and `types.ts` (generated DB types — do not hand-edit, regenerate from schema instead)

### Conventions

- Name files in camelCase (e.g. `CreateListingForm.tsx`), including components.
- Never commit PII (e.g. user emails) into code, migrations, or seed data.
- Path alias `@/*` maps to `src/*` (configured in `vite.config.ts` and `tsconfig`).

## Known gaps / in-progress work

- Image upload in conversations is not yet implemented (see `README_TODO.md`).
