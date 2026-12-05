# 🎨 Design System - CreamTask

## 1. Colors (Berdasarkan Stitch)
### Light Mode
- **Surface (Background):** `#FFFBF0`
- **Card Surface:** `#FFFDF8`
- **Primary Accent:** `#FFC107`
- **Primary Soft:** `#FFF0C2`
- **Text Main:** `#201B11`
- **Text Variant:** `#5C5343`
- **Danger (High Priority):** `#C92A1D`
- **Danger Soft:** `#FDE8E6`
- **Success:** `#4CAF50`
- **Tag Lavender:** `#EFE8FF`

### Dark Mode
- **Surface:** `#1E1E1E`
- **Card Surface:** `#282828`
- **Text Main:** `#F5F5F5`
- **Text Variant:** `#A8A8A8`
- **Outline Card:** `#383838`

## 2. Typography
- **Headline / Title:** `Red Hat Display` (Weight: 600, 700).
- **Body / Label:** `Instrument Sans` (Weight: 400, 500, 600).

## 3. Shapes & Spacing
- **Border Radius:** `12px` (Cards), `16px` (Bottom Sheets), `24px` (FABs/Buttons), `999px` (Pills/Badges).
- **Padding:** Standard margin layar `20px`, padding dalam card `16px`, gap antar item `8px` / `12px`.

## 4. Komponen UI Spesifik
- **Task Card:** Background `#FFFDF8`, border tipis `#F5DFAF`. Sisi kiri ada garis vertikal setebal `4px` berwarna Merah/Oranye/Hijau sesuai prioritas.
- **XP Indicator:** Berbentuk *Pill*, background `#FFF0C2`, ikon Bintang (⭐), teks "Lv. X | Y / Z XP" dengan font kecil, dan *progress bar* mini.
- **Progress Ring:** Gunakan `CustomPainter` di Flutter. Lingkaran abu-abu sebagai *track*, dan lingkaran oranye berjalan sesuai persentase.
- **Notifikasi:** Harus muncul melayang di atas layar (Heads-Up) dengan *action buttons* hijau (Done) dan oranye (Snooze).