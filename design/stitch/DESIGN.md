---
name: Campus Compass
colors:
  surface: '#f8f9ff'
  surface-dim: '#cbdbf5'
  surface-bright: '#f8f9ff'
  surface-container-lowest: '#ffffff'
  surface-container-low: '#eff4ff'
  surface-container: '#e5eeff'
  surface-container-high: '#dce9ff'
  surface-container-highest: '#d3e4fe'
  on-surface: '#0b1c30'
  on-surface-variant: '#444651'
  inverse-surface: '#213145'
  inverse-on-surface: '#eaf1ff'
  outline: '#757682'
  outline-variant: '#c5c5d3'
  surface-tint: '#4059aa'
  primary: '#00236f'
  on-primary: '#ffffff'
  primary-container: '#1e3a8a'
  on-primary-container: '#90a8ff'
  inverse-primary: '#b6c4ff'
  secondary: '#855300'
  on-secondary: '#ffffff'
  secondary-container: '#fea619'
  on-secondary-container: '#684000'
  tertiary: '#00312c'
  on-tertiary: '#ffffff'
  tertiary-container: '#004942'
  on-tertiary-container: '#4ebdb0'
  error: '#ba1a1a'
  on-error: '#ffffff'
  error-container: '#ffdad6'
  on-error-container: '#93000a'
  primary-fixed: '#dce1ff'
  primary-fixed-dim: '#b6c4ff'
  on-primary-fixed: '#00164e'
  on-primary-fixed-variant: '#264191'
  secondary-fixed: '#ffddb8'
  secondary-fixed-dim: '#ffb95f'
  on-secondary-fixed: '#2a1700'
  on-secondary-fixed-variant: '#653e00'
  tertiary-fixed: '#89f5e7'
  tertiary-fixed-dim: '#6bd8cb'
  on-tertiary-fixed: '#00201d'
  on-tertiary-fixed-variant: '#005049'
  background: '#f8f9ff'
  on-background: '#0b1c30'
  surface-variant: '#d3e4fe'
typography:
  display:
    fontFamily: Plus Jakarta Sans
    fontSize: 36px
    fontWeight: '800'
    lineHeight: 44px
    letterSpacing: -0.02em
  headline-lg:
    fontFamily: Plus Jakarta Sans
    fontSize: 30px
    fontWeight: '700'
    lineHeight: 38px
    letterSpacing: -0.02em
  headline-lg-mobile:
    fontFamily: Plus Jakarta Sans
    fontSize: 26px
    fontWeight: '700'
    lineHeight: 32px
    letterSpacing: -0.015em
  headline-md:
    fontFamily: Plus Jakarta Sans
    fontSize: 22px
    fontWeight: '600'
    lineHeight: 28px
    letterSpacing: -0.01em
  headline-sm:
    fontFamily: Plus Jakarta Sans
    fontSize: 18px
    fontWeight: '600'
    lineHeight: 24px
    letterSpacing: 0em
  body-lg:
    fontFamily: Plus Jakarta Sans
    fontSize: 16px
    fontWeight: '400'
    lineHeight: 24px
  body-md:
    fontFamily: Plus Jakarta Sans
    fontSize: 14px
    fontWeight: '400'
    lineHeight: 20px
  body-sm:
    fontFamily: Plus Jakarta Sans
    fontSize: 12px
    fontWeight: '400'
    lineHeight: 16px
  label-lg:
    fontFamily: Plus Jakarta Sans
    fontSize: 14px
    fontWeight: '600'
    lineHeight: 20px
    letterSpacing: 0.01em
  label-md:
    fontFamily: Plus Jakarta Sans
    fontSize: 12px
    fontWeight: '600'
    lineHeight: 16px
    letterSpacing: 0.02em
  label-sm:
    fontFamily: Plus Jakarta Sans
    fontSize: 10px
    fontWeight: '700'
    lineHeight: 14px
    letterSpacing: 0.04em
rounded:
  sm: 0.25rem
  DEFAULT: 0.5rem
  md: 0.75rem
  lg: 1rem
  xl: 1.5rem
  full: 9999px
spacing:
  gutter: 1rem
  gutter-sm: 0.75rem
  margin: 1rem
  margin-tablet: 1.5rem
  margin-desktop: 2rem
  space-xs: 0.25rem
  space-sm: 0.5rem
  space-md: 1rem
  space-lg: 1.5rem
  space-xl: 2rem
---

## Brand & Style

The design system projects a reliable, civic-minded, and optimistic personality tailored for university campus ecosystems. Its primary mission is reducing the cognitive load and stress of losing valuable items through communal helpfulness and effortless retrieval. 

The aesthetic fuses **Modern Clean Utility** with **Friendly Academic Structure**:
- **Trustworthy & Authoritative**: Grounded deep blues evoke institutional integrity and safety without feeling bureaucratic.
- **Vibrant & Action-Oriented**: High-visibility safety ambers and sharp status colors guide students, faculty, and campus security quickly to critical actions.
- **Approachable & Calm**: Generous negative space, soft structural cards, and crisp typography instill reassurance and order in high-stress moments.

## Colors

The palette balances institutional calm with high-visibility functional cues:

- **Primary (`#1E3A8A` - Deep Collegiate Navy)**: Anchors global identity, high-priority primary actions, top navigation chrome, and core brand elements.
- **Secondary (`#F59E0B` - Campus Amber)**: Serves as the energetic alert color for claims, pending notifications, verification highlights, and key interactive focal points.
- **Tertiary (`#0D9488` - Emerald / Teal)**: Dedicated to "FOUND" listings, success confirmations, and resolved lifecycle states.
- **Neutral (`#64748B` - Slate Core)**: Provides balanced hierarchy for secondary labels, borders, and contextual metadata, set against a pristine `#F8FAFC` slate canvas.

### Contextual Status System
- **Lost Pill / Badge**: Surface `#FFE4E6`, Text `#BE123C`, Border `#FDA4AF` (Rose/Crimson).
- **Found Pill / Badge**: Surface `#CCFBF1`, Text `#0F766E`, Border `#5EEAD4` (Teal/Emerald).
- **Lifecycle Statuses**:
  - `OPEN`: Surface `#EFF6FF`, Text `#1D4ED8`, Border `#BFDBFE`.
  - `MATCHED`: Surface `#FEF3C7`, Text `#B45309`, Border `#FDE68A`.
  - `RESOLVED`: Surface `#ECFDF5`, Text `#047857`, Border `#A7F3D0`.

## Typography

The design system relies entirely on **Plus Jakarta Sans** across all roles. Its geometric foundation combined with warm, humanist contours offers both immediate legibility at small sizes and approachable modern energy at display scales.

- **Headlines**: Weighted at Bold (700) or SemiBold (600) with slight negative tracking to preserve structural tightness.
- **Body Text**: Tuned for maximum scanning speed across short descriptions, item locations, and timestamps.
- **Labels & Badges**: Set in SemiBold and Bold weights with subtle positive letter spacing to keep badges, item types, and timestamps distinct on mobile displays.

## Layout & Spacing

The layout is built mobile-first, deploying a fluid responsive grid structured around a consistent 4px/8px incremental base:

- **Mobile (<640px)**: 4-column layout with `1rem` (16px) margins and `0.75rem` (12px) gutters. Maximizes viewport efficiency while avoiding accidental edge-tap interactions.
- **Tablet (640px–1024px)**: 8-column layout with `1.5rem` (24px) margins and `1rem` (16px) gutters. Uses split viewports for simultaneous feed scanning and item detail previewing.
- **Desktop / Admin Hub (>1024px)**: 12-column layout bounded by a max-width container of `1200px` centered with variable margins.

Component density emphasizes quick thumb reachability on mobile touch screens, reserving the bottom 80px for primary tab navigation and persistent floating reporting actions.

## Elevation & Depth

Visual hierarchy uses a refined hybrid of **tonal layering** and **low-opacity ambient tinted shadows**:

- **Layer 0 (Canvas)**: Neutral background `#F8FAFC`.
- **Layer 1 (Card / Surface)**: Pure `#FFFFFF` surfaces paired with a crisp `1px` structural outline (`#E2E8F0`). Subtle ambient drop: `0px 1px 3px rgba(15, 23, 42, 0.05)`.
- **Layer 2 (Floating Action & Modals)**: Elevated cards, dropdown menus, and popovers utilize `0px 4px 12px rgba(30, 58, 138, 0.08)` to softly inject the primary navy brand color into foreground elements.
- **Layer 3 (Bottom Navigation & Overlays)**: Bottom bar is docked with a soft directional top-shadow: `0px -2px 10px rgba(15, 23, 42, 0.04)` combined with an ultra-fine border `#F1F5F9`.

## Shapes

The design system implements a **Level 2 (Rounded)** curvature language:

- **Base Radius (`0.5rem` / 8px)**: Inputs, small pills, tags, and tertiary buttons.
- **Card Radius (`1rem` / 16px)**: Primary feed cards, detail modular sections, and image containers.
- **Modal & Sheet Radius (`1.5rem` / 24px)**: Bottom sheets, dialogs, and campus location map popovers.
- **Interactive Pills (`9999px`)**: Status chips, category filter selectors, and primary FAB buttons maintain full organic curvature for instant affordance.

## Components

### Buttons
- **Primary Action**: Solid `#1E3A8A` background with crisp white typography. Height: 48px on mobile for accessibility. Border radius: 12px.
- **Secondary / Safety Action**: Solid `#F59E0B` with dark `#78350F` typography for high-visibility triggers (e.g., "I Found This").
- **Ghost / Outlined**: Transparent surface with 1.5px border in `#CBD5E1` and navy text.

### High-Contrast Item Badges
- **LOST Tag**: `#FFE4E6` background, `#BE123C` text, paired with a solid miniature indicator dot.
- **FOUND Tag**: `#CCFBF1` background, `#0F766E` text, signaling availability and security turn-in.

### Status Pills
- Compact, fully rounded pills (padding: `4px 10px`) placed prominently on item cards:
  - `OPEN`: Navy-blue tinted container (`#EFF6FF`).
  - `MATCHED`: Warm amber-gold container (`#FEF3C7`).
  - `RESOLVED`: Calm emerald container (`#ECFDF5`).

### Cards
Lost & Found feed cards use white surfaces, a 16px corner radius, and a 1px border (`#E2E8F0`). Cards are arranged in a horizontal or vertical dual layout featuring an item image thumbnail with an integrated tag overlay (Lost/Found), item title, location marker with building/room details, timestamp, and status pill.

### Form Inputs & Search
- Inputs feature a 48px height, a 10px corner radius, `#FFFFFF` background, and a `#CBD5E1` border that transitions to a 2px `#1E3A8A` outline upon focus.
- Search headers include quick-filter chip carousels directly beneath the search input for filtering by campus zone (e.g., "Student Union", "Library", "Athletics Complex").

### Bottom Tab Bar (Mobile Navigation)
- Height: 64px + safe area inset.
- Fixed at the bottom of the viewport with a frosted `#FFFFFF` background (95% opacity with blur).
- 4 navigation anchors: **Feed**, **Map**, **Report (+)** (highlighted primary CTA), **My Claims**, and **Profile**.