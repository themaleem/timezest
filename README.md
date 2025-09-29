# Timezest Free Slot Finder

This script fetches booked appointments for a **single day**, finds all free periods of **at least 60 minutes** between **08:00–17:00 UTC** (or between start & end time specified), and outputs them as ISO-8601 intervals.

## Features

- Pure Ruby implementation — **no Date/Time gems** .
- Linear-time gap detection with early exit when the workday is fully booked.
- Clear, custom error handling for bad input or network issues.
- Easy to run as a standalone CLI or integrate as a module.

---

## Usage

### 1. Install dependencies

```
bundle install
```

(or just `gem install httparty` if you’re not using Bundler)

### 2. Run the script

```
ruby main.rb <url> <yyyy-mm-dd>
```

Example:

```
ruby main.rb https://pastebin.com/raw/mRcP4YLc 2021-03-03
```

This prints an array of ISO-8601 free timeblock intervals, e.g.

```
[
  ["2021-03-03T08:00", "2021-03-03T09:00"],
  ["2021-03-03T09:30", "2021-03-03T12:00"]
]
```

---

## File Structure

```
lib/free_time_slots.rb       # Core logic in a module
main.rb                      # CLI entry point
spec/                        # RSpec tests
```

---

## Assumptions

- **Single day only** – all appointments belong to the same calendar day of YYYY-MM-DD specified as arg.
- **UTC** – all times are already in UTC (or at least the same zone).
- **Minute precision** – seconds are ignored.
  _If seconds were required, calculations would use total seconds instead of minutes and divide by `3600` to maintain 60-minute thresholds._
- **Sorted or not** – input is sorted inside `fetch_and_sort_booked_slots`, so callers needn’t pre-sort.
- **Misordered input** – if any appointment has `startTime > endTime`, it is skipped as bad data.
- **Network reliability** – transient HTTP errors are raised; callers can retry.

---

## Design Trade-offs

- **Complexity** – sorting is `O(n log n)`, scanning is `O(n)`, so overall efficient for thousands of slots.
- **Error handling** – explicit custom errors for invalid JSON, missing keys, or malformed times. Fail-fast so production callers can catch and decide whether to retry or report.
- **Pure Ruby arithmetic** – avoids external time libraries, keeping usage simple but requiring careful validation.
- **Production adaptations**

  - **Time zones**: in a real system you’d normalise all incoming times to UTC or a single zone.
  - **Large data**: for very large payloads, you could stream results and process timeblocks in batches.

---

## Testing

RSpec tests cover:

- Normalising times (valid data, missing keys, wrong types).
- Free-block detection with overlapping and edge-minute cases.
- Full-day ISO interval formatting.
- End-to-end integration scenario.

Run them with:

```
rspec
```

---

## Example Workflow in Code

```ruby
require_relative 'lib/free_time_slots'

url  = 'https://pastebin.com/raw/mRcP4YLc'
date = '2021-03-203'

raw   = TimezestFreeSlots.fetch_and_sort_booked_slots(url)
norm  = TimezestFreeSlots.normalize_booked_slots(raw)
gaps  = TimezestFreeSlots.free_blocks(norm)
free  = TimezestFreeSlots.free_blocks_to_iso_8601(date, gaps)

puts free
```
