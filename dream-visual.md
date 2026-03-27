---
description: Generate a surreal dream image prompt from today's Claude sessions
---

Collect all session activity from a day and synthesize it into a surreal dream image prompt suitable for an image generation model (DALL-E, Flux, Stable Diffusion, etc.).

## Steps

1. Run the dream material collector script:
   ```bash
   ~/.claude/scripts/collect-dream-material.sh $ARGUMENTS
   ```
   If no arguments given, it defaults to today's date. Pass a date like `2025-03-25` for a specific day.

2. Read the output carefully. Identify:
   - The **themes** of the day (what domains were worked on)
   - The **emotions** (frustration, breakthroughs, curiosity, tedium)
   - The **objects and metaphors** that naturally arise from the work (code as architecture, debugging as excavation, research as exploration, etc.)
   - **Transitions** between projects (context switches are jarring — represent them as surreal scene breaks)

3. Synthesize a **dream narrative** — a short paragraph (3-5 sentences) describing what this day "felt like" as a dream. Write in second person present tense ("You are standing in..."). Mix the technical with the surreal. The dream should feel personal and specific, not generic.

4. Generate an **image generation prompt** optimized for a visual AI model. Follow these rules:
   - Start with the art style (e.g., "Digital painting in the style of...", "Surrealist oil painting", "Dreamlike watercolor")
   - Describe a single cohesive scene, not a collage
   - Transform technical concepts into visual metaphors (e.g., "legacy code" → crumbling stone building, "memory files" → glowing journals, "debugging" → untangling luminous threads)
   - Include lighting, mood, color palette
   - Keep it under 200 words — image models work best with focused prompts
   - Do NOT include text-in-image instructions (models are bad at text rendering)
   - Do NOT mention programming, code, computers, or screens directly — everything should be metaphorical

5. Output both the dream narrative and the image prompt in this format:

## Output Format

```
## Dream Narrative

[The 3-5 sentence dream narrative]

## Image Prompt

[The image generation prompt, ready to paste]

## Sessions Digested

[One-line summary per project session, e.g. "my-app: debugged auth flow"]
```
