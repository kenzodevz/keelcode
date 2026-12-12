---
name: keelcode-help
description: Explain KeelCode simply. Use when the user says help, asks what you can do, how to use it, which commands exist, or seems unsure how to start.
---

# Help

## Quick card

1. Run `bash .agents/scripts/keelcode status` (skip it if `.agents/` doesn't exist).
2. Reply in the user's language, short and friendly, in this shape:
   - **One line:** "I'm using KeelCode: I plan, test and check my work, so you get working code with proof."
   - **How to use:** "Just tell me what you want in normal words. Typos are fine." Give 2–3 examples that fit *this* project, using the profile to pick them.
   - **Helpful words:** `quick:`, `full:`, `learning mode on`.
   - **This project:** the status lines (set up, learning mode, lessons, last check) and its *Next step*.
3. If the user asked about something specific (commands, learning mode, past chats, designs, turning it off), answer only that. Use the matching row in [references/guide.md](references/guide.md).
4. End with one question: "What would you like to do?"

Keep it under 20 lines. No skill names unless they ask, because users never need to type them.
