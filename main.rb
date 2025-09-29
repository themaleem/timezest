# frozen_string_literal: true

require_relative 'lib/free_time_slots'

if ARGV.size != 2
  warn 'Usage: ruby free_slots.rb <appointments_url> <YYYY-MM-DD>'
  exit 1
end

# url = 'https://pastebin.com/raw/mRcP4YLc'
# empty array
# url = 'https://gist.githubusercontent.com/themaleem/8bbf561ee7f79cb2e0f39f28686ca666/raw/70aa969072d1205b96e334d2a4a99f78e0e5677d/gistfile1.txt'
url  = ARGV[0]
date = ARGV[1]

puts FreeTimeSlots.main(url, date)
