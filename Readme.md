# Personal Bank

A personal expense tracker. It started as a C++ command-line program and has been
ported to a native iOS app (`IOSApp/`).

---

## iOS App: Expense Tracker

### Requirements
- iOS 17.0+
- Xcode with Swift 5.9+
- Built with SwiftUI, SwiftData (local storage) and Swift Charts

### Running
Open `IOSApp/ExpenseTracker.xcodeproj` in Xcode and run on an iOS 17+ simulator
(for example, iPhone 15) or a device. To build from the command line:

```sh
xcodebuild -project IOSApp/ExpenseTracker.xcodeproj -scheme ExpenseTracker \
  -destination 'platform=iOS Simulator,name=iPhone 15' build
```

Unit tests are in `IOSApp/ExpenseTrackerTests/`.

### Features

**Month dashboard**
- The app opens to the current month.
- At the top is the month's total spending.
- Below that is the list of all purchases for the month. A sort selector above the
  list orders it by date, by price (high to low) or by price (low to high).
- Next to the sort selector, a Day menu filters the list to a single day of the month
  ("All days" by default; only days with purchases are offered). It works together with
  the sort and resets when you switch months. It affects only the list: the total and
  charts always cover the whole month.
- Below the list are the charts: a pie chart shows the share of spending per category
  (for example, `25%` Groceries), followed by the comparison and trend views.
  Months with no expenses are shown without errors.

**Month selector**
- The button at the top right lists the last 12 months. Choosing one opens the same
  dashboard for that month.

**Adding an expense (`+` button)**
- **Date:** defaults to today and can be set to any day from the last 12 months up to today (earlier or later dates can't be picked).
- **Name:** optional, up to 100 characters. An expense with no name is shown as "Unnamed".
- **Price:** required. It must be a number between `0.01` and `1,000,000`. Save stays
  disabled until the price is valid.
- **Category:** Groceries, Transport, Dining, Entertainment, Utilities or Other
  (default: Other).
- Amounts are plain numbers: the app never stores or shows a currency symbol.

**Removing an expense**
- Swipe left on an item to delete it. The total, pie chart and list update right away.

**Comparison with previous months**
- For the selected month, the app compares total spending and each category with the
  average of the previous months (up to 11), shown as a percentage change.
- Green means at least 50% below the average; red means at least 50% above it.
- Months before your first recorded expense are not counted, so they don't pull
  the average down.

**Trends plot**
- A line chart over the last 12 months, with two views:
  - **Category share:** the percentage of each month's spending in each category.
  - **Total spending:** the total amount per month.

**Dark theme**
- The app uses a dark appearance throughout.

### Data retention
Data is kept for a rolling 12 months. Each time the app launches, expenses older than
12 months are deleted automatically.

### Security features

**Rate limit on adding and removing expenses**

Only one add or delete is allowed per second. This prevents the app from being
overloaded by rapid repeated actions, such as many fast taps or swipes.

- If you try to save a new expense less than one second after the last add or delete,
  the save is rejected. The Add screen stays open with what you entered and shows a
  short "Please wait" notice, so you can just tap Save again.
- Extra swipe-to-delete actions within that second are ignored.
- Blocked attempts don't restart the one-second wait.
- The timer uses the device's uptime clock, not the wall-clock time, so changing the
  device's date or time can't get around it.

**Data protection**

Your expenses never leave the device, and they are protected while stored on it.

- **Stored only on the device:** there is no iCloud sync and no server. The data is
  kept only in the app's local database.
- **Encrypted when the device is locked:** the database and its supporting files use
  iOS's strongest file protection (`FileProtectionType.complete`). The data can be
  read only while the device is unlocked.
- **Not included in backups:** the data folder is excluded from iCloud and computer
  backups, so copies of it don't end up anywhere else.
- **No data in error messages:** if the database can't be opened, the error message
  doesn't include any file paths or stored data.

---

## Original C++ command-line version

The C++ source files in the root folder (`main.cpp`, `Item`, `Month`, `Year`, `User`,
`UserInput`, `Logger`, ...) are the original program the iOS app was ported from.

### Requirements
A file path where the program stores all past transactions.

### How to use
At first the program loads or creates a file to store the payments.

Next, the program asks a series of questions: whether to add a new payment, see the
total, or end the program. Answer in the format the program asks for; otherwise it
starts a new request.

Payments are stored by month and year (mm/yyyy), without the day.
