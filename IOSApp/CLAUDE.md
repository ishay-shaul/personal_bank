# Personal Expense Tracker (iOS)

## Source to Port
The existing C++ expense tracker in the parent directory: `../Readme.md` (overview) and `../main.cpp` (entry point), plus the supporting `../*.cpp` / `../*.h` files (`Item`, `Month`, `Year`, `User`, `UserInput`, `Logger`, ...). Port its behavior to the iOS app described below; do not modify the C++ files.

## Tech Stack
- iOS 17.0+, Swift 5.9+, SwiftUI, SwiftData (local persistence), Swift Charts.
- **iOS only.** Avoid macOS-only APIs. Always build against an iOS Simulator destination (e.g. `-destination 'platform=iOS Simulator,name=iPhone 15'` with an iOS 17+ runtime).

## Multi-Agent Workflow
Coordinate the agents in `.claude/agents/` in this order:
1. `ios-developer` reads `../Readme.md` / `../main.cpp` (the source to port) and implements the app.
2. `security-specialist` audits local data protection, input validation, and privacy compliance, fixing any issues.
3. `manager` verifies every requirement in this file and runs `xcodebuild` on an iOS 17+ simulator until the build passes with zero errors.

## Data Model (`Expense` `@Model`)
| Property | Type | Notes |
|---|---|---|
| `id` | `UUID` | default `UUID()` |
| `date` | `Date` | default `.now` |
| `name` | `String` | default `""`; maximum 100 characters |
| `price` | `Decimal` | required; finite, between `0.01` and `1000000` inclusive; plain numeric value only. **Never store or display currency symbols or codes.** |
| `type` | `ExpenseType` | enum, `Codable, CaseIterable`: `.groceries`, `.transport`, `.dining`, `.entertainment`, `.utilities`, `.other`; default `.other` |

## Retention Policy
Keep data for a rolling 12-month window. Automatically delete records older than 12 months on app launch.

## User Flows & Validation
- **Add Expense (`+` button):**
  - `date`: defaults to today (`.now`), bounded to the past 12 months.
  - `name`: defaults to `""`; maximum 100 characters (enforced in the UI and the model); display a clean fallback such as `"Unnamed"` when empty.
  - `price`: required. Disable Save and reject if empty, non-numeric, non-finite (NaN/infinity), below `0.01`, or above `1000000`. Enforce in both the UI and the model.
  - `type`: defaults to `"Other"`.
- **Remove Expense:** swipe-to-delete (`.onDelete`) on list items, immediately updating the total, pie chart, and list.
- **Rate Limit:** adding or removing an expense is limited to one action per second. Any add or delete attempt within 1 second of the previous successful add/delete is rejected: the Add sheet stays open with its entered data (showing a brief "Please wait" notice), and extra swipe-deletes are ignored. Use a monotonic clock (e.g. `ProcessInfo.systemUptime`), not wall-clock time.

## UI & Navigation
- **Reusable Month Dashboard View** (`MonthDashboardView`, a single view for current and historical months):
  - Top: total sum of expenses for the active month (plain numeric value, no currency symbol).
  - Middle: pie chart via Swift Charts (`SectorMark`) showing spending percentage by `type` (e.g. `25%` Groceries). Handle `0`-expense months cleanly with no division-by-zero errors.
  - Bottom: all purchased products for the active month, with a sort selector aligned to the right above the list: (1) Chronological, (2) Price: High to Low, (3) Price: Low to High.
- **Navigation:** opens to the **Current Month** by default. A top-right toolbar button opens a **Month Selector** listing the last 12 months; selecting a month renders the exact same dashboard layout scoped to that month.
