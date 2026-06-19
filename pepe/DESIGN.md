---
name: Sentient Amphibian Interface
colors:
  surface: '#131313'
  surface-dim: '#131313'
  surface-bright: '#393939'
  surface-container-lowest: '#0e0e0e'
  surface-container-low: '#1c1b1b'
  surface-container: '#201f1f'
  surface-container-high: '#2a2a2a'
  surface-container-highest: '#353534'
  on-surface: '#e5e2e1'
  on-surface-variant: '#bfcab9'
  inverse-surface: '#e5e2e1'
  inverse-on-surface: '#313030'
  outline: '#899484'
  outline-variant: '#3f4a3d'
  surface-tint: '#7ddc7a'
  primary: '#7ddc7a'
  on-primary: '#00390a'
  primary-container: '#46a34a'
  on-primary-container: '#003208'
  inverse-primary: '#006e1c'
  secondary: '#c8c6c7'
  on-secondary: '#303031'
  secondary-container: '#49494a'
  on-secondary-container: '#bab8b9'
  tertiary: '#00e475'
  on-tertiary: '#003918'
  tertiary-container: '#00a754'
  on-tertiary-container: '#003114'
  error: '#ffb4ab'
  on-error: '#690005'
  error-container: '#93000a'
  on-error-container: '#ffdad6'
  primary-fixed: '#98f994'
  primary-fixed-dim: '#7ddc7a'
  on-primary-fixed: '#002204'
  on-primary-fixed-variant: '#005313'
  secondary-fixed: '#e5e2e3'
  secondary-fixed-dim: '#c8c6c7'
  on-secondary-fixed: '#1b1b1c'
  on-secondary-fixed-variant: '#474647'
  tertiary-fixed: '#62ff96'
  tertiary-fixed-dim: '#00e475'
  on-tertiary-fixed: '#00210b'
  on-tertiary-fixed-variant: '#005226'
  background: '#131313'
  on-background: '#e5e2e1'
  surface-variant: '#353534'
typography:
  headline-xl:
    fontFamily: Geist
    fontSize: 48px
    fontWeight: '700'
    lineHeight: '1.1'
    letterSpacing: -0.02em
  headline-lg:
    fontFamily: Geist
    fontSize: 32px
    fontWeight: '600'
    lineHeight: '1.2'
    letterSpacing: -0.01em
  headline-lg-mobile:
    fontFamily: Geist
    fontSize: 24px
    fontWeight: '600'
    lineHeight: '1.2'
  body-md:
    fontFamily: Inter
    fontSize: 16px
    fontWeight: '400'
    lineHeight: '1.6'
  code-sm:
    fontFamily: JetBrains Mono
    fontSize: 13px
    fontWeight: '500'
    lineHeight: '1.5'
  label-caps:
    fontFamily: JetBrains Mono
    fontSize: 11px
    fontWeight: '700'
    lineHeight: '1'
    letterSpacing: 0.1em
rounded:
  sm: 0.125rem
  DEFAULT: 0.25rem
  md: 0.375rem
  lg: 0.5rem
  xl: 0.75rem
  full: 9999px
spacing:
  unit: 4px
  container-max: 1200px
  gutter: 24px
  margin-mobile: 16px
  margin-desktop: 40px
---

## Brand & Style
The design system establishes a high-performance, technical environment that merges the precision of a cutting-edge AI terminal with a subversive, playful undertone. It targets power users who appreciate sophisticated, developer-centric aesthetics but reject the self-importance of traditional corporate AI. 

The visual style is a hybrid of **Minimalism** and **Modern Corporate**, utilizing a "Tactical Dark" foundation. It leverages deep charcoal surfaces and high-contrast accents to evoke a "Jarvis-style" command center, while the specific use of green hues provides a subtle nod to internet culture without compromising the professional utility of the interface. The emotional response is one of calm control, high-tech efficiency, and a quiet, knowing wit.

## Colors
The palette is strictly dark-mode, designed for long-session focus and visual depth.

- **Primary (Pepe Green):** `#43A047`. Used for high-priority actions, active states, and terminal cursors. It is the lifeblood of the interface.
- **Secondary (Deep Slate):** `#1A1A1B`. Used for elevated surface containers and structural partitioning.
- **Tertiary (Vibrant Lime):** `#00E676`. Reserved for hover states, success indicators, and data visualizations requiring extra "pop."
- **Neutral (True Deep):** `#121212`. The base background color, providing a void-like canvas for the UI.
- **Accents:** Use a series of low-opacity green washes (10-15%) for subtle background highlights behind critical data points.

## Typography
The typographic hierarchy emphasizes technical clarity. 

- **Display & Headlines:** Use **Geist** for its aggressive, minimal geometry. This anchors the "high-tech" narrative.
- **Body:** **Inter** provides maximum legibility for AI responses and long-form data.
- **Technical Labels:** **JetBrains Mono** is utilized for metadata, timestamps, and system status, reinforcing the developer-tool aesthetic. 
- **Formatting:** All labels and system headers should be displayed in uppercase with increased letter spacing to mimic military-grade HUDs.

## Layout & Spacing
The layout follows a **Fixed Grid** philosophy for the central content area to maintain a focused, "console" feel, while the background remains expansive. 

- **Grid:** A 12-column grid with a strictly enforced 24px gutter.
- **Focus:** Content is centered with generous outer margins to simulate a HUD (Heads-Up Display) effect.
- **Responsive:** On mobile, the layout collapses into a single column with a 16px safe area. On desktop, the central container is capped at 1200px to prevent visual scanning fatigue.
- **Rhythm:** Use a 4px baseline grid. All padding and margins must be multiples of 4 (e.g., 8, 16, 24, 32, 64).

## Elevation & Depth
Depth is achieved through **Tonal Layering** and **Low-Contrast Outlines** rather than traditional shadows.

1.  **Level 0 (Floor):** `#121212` - The base background.
2.  **Level 1 (Card/Container):** `#1A1A1B` - Elevated surfaces.
3.  **Level 2 (Active/Modal):** `#242426` - Temporary or high-focus surfaces.

**Borders:** Use 1px solid borders for all containers. Border color should be `#2E2E30` for inactive states and the primary green (`#43A047`) for active/focus states. 
**Glow:** Apply a very soft, 10px blur "bloom" effect using the primary green at 20% opacity behind critical active elements to simulate a light-emitting screen.

## Shapes
The shape language is "Soft-Technical." Sharp corners are avoided to keep the interface feeling modern and engineered, but radii are kept tight to maintain a serious, structured look.

- **Base Radius:** 4px (Soft) for all buttons, inputs, and small cards.
- **Large Radius:** 8px (Rounded-LG) for main content containers and the primary chat module.
- **Interactive Elements:** Use sharp 0px corners specifically for "Status Tags" or "Code Snippets" to differentiate system data from user-interactive components.

## Components
- **Buttons:** Primary buttons are solid `#43A047` with black text. Secondary buttons are ghost-style with a 1px border and green text. Use a 2px horizontal "loading bar" at the bottom of buttons during AI processing.
- **Input Fields:** Minimalist text entries with no background, only a bottom border. The border glows when the field is focused. Include a monospaced "COMMAND >" prefix.
- **Cards:** No shadows. Use 1px borders. Header areas of cards should have a slightly darker background (`#151516`) and be separated by a 1px line.
- **Status Chips:** Small, rectangular, uppercase text. Use the primary green for "Online" and a muted grey for "Idle."
- **Scrollbars:** Ultra-thin (4px), dark grey, with a primary green thumb that appears only on hover.
- **The "Pepe" Accent:** Small, abstract geometric patterns (like a 3x3 dot grid) in the corner of containers, colored in the primary green, serving as a subtle brand signature without using literal imagery.