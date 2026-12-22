# Atelier Cookbook

An advanced Flutter cookbook application built with **`una: ^0.1.5`** and backed by **Supabase** (`cookbook` schema, `cookbook-images` Storage bucket, and the `estimate-nutrition` Edge Function).

## Features

- **Bilingual (Deutsch & English)**: Defaults to German with an instant language switcher in **Einstellungen / Settings** and on the sign-in screen. Translates the entire UI, all 119 pre-seeded USDA ingredients (`name_de`), units (`EL`, `TL`, `Stk.`, `Zehe`, etc.), categories, dates, and starter recipes.
- **Recipe Library**: Search by title, ingredient, cuisine, or tag; filter by category & favorites; sort by recency, speed, calories, rating, or A–Z; 1-tap curated starter recipes.
- **Cover Photo Uploads**: Upload, preview, replace, and delete cover images in Supabase Storage (`cookbook-images/<user_id>/...`).
- **Hybrid Smart Ingredients & Live Nutrition**:
  - Normalized `cookbook.ingredients` catalog pre-seeded with **119 USDA everyday ingredients** (calories, protein, carbs, fat, fiber per 100g + realistic unit weights).
  - Natural-language quick-add parser (`"200g chicken breast, diced"`, `"1.5 tbsp olive oil"`, `"3 eggs"`) with live catalog autocomplete.
  - One-tap **Smart Estimate** (`estimate-nutrition` Edge Function): uses **Gemini 2.5 Flash** when `GEMINI_API_KEY` is set in Supabase secrets, and automatically falls back to the free **Open Food Facts** API — caching results in your personal catalog for instant reuse.
  - Real-time **Macro Donut Chart** (`UnaDonutChart`) & serving scaler.
- **Step-by-Step Cook Mode**: Full-screen distraction-free cooking assistant with progress tracking, live multi-step countdown timers, and an ingredients checklist sheet.
- **Weekly Meal Planner**: Plan Breakfast/Lunch/Dinner/Snacks across the week with a weekly calorie bar chart, daily calorie/protein goal progress, and 1-tap **Shop Week** list generation.
- **Aisle-Grouped Shopping List**: Automatically merges ingredient quantities across recipes and meal plans, grouped by grocery aisle with swipe-to-delete.
- **Customizable Una Theme**: Switch between Light/Dark/System, all 7 Una color schemes (`Ember`, `Forest`, `Slate`, `Ocean`, `Rose`, `Iris`, `Graphite`), and all 4 Una styles (`Fluid`, `Crisp`, `Pebble`, `Sharp`).

## Running with FVM

This project uses FVM pinned to Flutter `3.51.0-0.1.pre` (Dart `3.15.0`, required by `una: ^0.1.5`):

```bash
fvm flutter pub get
fvm flutter run
```

## Optional: Enable Gemini AI for Nutrition Estimation

The `estimate-nutrition` Edge Function works out of the box using Open Food Facts. To prefer **Gemini 2.5 Flash** for faster and more accurate culinary estimates, set the secret in your `Super` Supabase project:

```bash
cd ../Super
supabase secrets set GEMINI_API_KEY=your_gemini_api_key
```
