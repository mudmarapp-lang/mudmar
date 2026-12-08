# AI screens audit and implementation plan

Reference: Figma section 85:3113, screens 45–52.

The design provides an Arabic conversation starter, preference follow-ups, location sheet, search progress, recommendations, refinements, comparison shortcuts, and no-match recovery. Reuse the app's paper/brand/soft colors, Thmanyah typography, venue cards, favorites, map selection, and comparison screen. Treat these as states of one conversation rather than separate routes.

Missing behavior: request errors/retry, rate limits, authentication, keyboard and small-screen layout, pagination, actual catalog matching, and booking date/time. The existing slot picker also ends at a placeholder despite working server reservation APIs.

## Implementation

1. Install Laravel AI; configure server-only OpenRouter credentials/model. Authenticate and rate-limit the assistant endpoint. Use structured output and validate both incoming state and AI output. Keep complete preferences across refinements. No database writes or booking permissions for the AI.
2. Build a scrollable RTL chat with pinned composer, starter/reply actions, live loading/error/retry, and reset. Query existing catalog endpoints with interpreted filters; fetch subsequent pages only on scroll. Preserve search filters, deterministic ordering and stored rating totals.
3. Use live venue cards and existing favorites/comparison. Use city/district text search and the existing GPS service rather than hardcoded example districts. Explain unavailable/unknown preferences instead of silently relaxing requirements. No-match alternatives require user action.
4. Add explicit booking date/time actions. Carry parsed date/time preferences into the existing availability picker; all shown times come from the server. Monthly package budgets remain separate from slot quotes. Add slot review/reserve/confirm with idempotent retry, current server prices and stale availability handling. Membership bookings continue through existing checkout.
5. Verify AI API auth, validation, provider failures and configuration, state preservation, bounded paging, frontend conversation/retry, date selection and slot handoff. Run PHP formatting and targeted backend/Flutter checks.

## Setup and limits

Set `OPENROUTER_API_KEY` and `OPENROUTER_MODEL` in the Laravel environment. Choose a model supporting structured output. Keys never enter Flutter. Conversations live in screen state; leaving and reopening starts a new conversation. No provider request is made until a signed-in user sends a message. Catalog results are rendered from live API data; the model does not invent result cards or availability. Date/time preference is not an availability filter: actual availability and slot prices are checked for a selected venue/resource/date/duration. This is stated in the UI. No online payment gateway is added; existing pay-on-arrival behavior applies.
