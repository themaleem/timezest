# frozen_string_literal: true

require 'httparty'
require 'json'

module FreeTimeSlots
  def self.main(url, date)
    raw = fetch_and_sort_booked_slots(url)
    norm = normalize_booked_slots(raw)
    free = free_blocks(norm)
    puts JSON.pretty_generate(free_blocks_to_iso_8601(date, free))
  end

  # Fetch raw timeslots & sort by startTime of ISO-8601 timestamps.
  # @param url [String] The URL of the timeslots
  # @return [Array] The sorted timeslots
  def self.fetch_and_sort_booked_slots(url)
    response = HTTParty.get(url, timeout: 10)

    raise "HTTP Error: #{response.code} #{response.message}" unless response.success?

    data = JSON.parse(response.body)
    raise "Unexpected data format: expected an Array, got #{data.class}" unless data.is_a?(Array)

    # Sort the timeslots by startTime of ISO-8601 timestamps.
    data.sort_by do |item|
      item.fetch('startTime')
    end
  rescue SocketError, HTTParty::Error => e
    raise "Network or HTTP error while fetching timeslots: #{e.message}"
  rescue JSON::ParserError => e
    raise "Invalid JSON: #{e.message}"
  rescue KeyError => e
    raise "Missing required key: #{e.message}"
  rescue StandardError => e
    raise "Unexpected error: #{e.message}"
  end

  # Strip the date from the startTime & endTime of ISO-8601 timestamps.
  # @param slots [Array] The timeslots
  # @return [Array] The normalized timeslots of HH:MM
  # @example
  #   normalize_booked_slots([{startTime: "2021-03-03T08:00:00+00:00", endTime: "2021-03-03T09:00:00+00:00"}])
  #   # => [["08:00", "09:00"]]
  def self.normalize_booked_slots(slots)
    raise "Expect an array of timeslots, got #{slots.class}" unless slots && slots.is_a?(Array)

    slots.map do |slot|
      # @note we do all these checks here so we're certain we don't have to worry about bad data in the rest of the code
      raise 'Missing required key: startTime' unless slot['startTime']
      raise 'Missing required key: endTime' unless slot['endTime']

      # further checks: raise if the timestamp strings are not valid ISO-8601 timestamps
      raise 'Invalid startTime format' unless slot['startTime'].include?('T')
      raise 'Invalid endTime format' unless slot['endTime'].include?('T')

      [
        slot['startTime'].split('T').last[0, 5],
        slot['endTime'].split('T').last[0, 5]
      ]
    end
  end

  # Find free blocks of ≥60mins inside 08:00–17:00
  # @param time_slots [Array] The timeslots of HH:MM
  # @return [Array] The free blocks of ≥60mins inside 08:00–17:00
  # @example
  #   free_blocks([["08:00", "09:00"], ["09:00", "10:00"]])
  #   # => [[10, 0, 17, 0]]
  def self.free_blocks(time_slots)
    raise "Expect an array of timeslots, got #{time_slots.class}" unless time_slots && time_slots.is_a?(Array)
    return [[8, 0, 17, 0]] if time_slots.empty?

    work_start = 8 * 60 # 8:00
    work_end = 17 * 60 # 17:00
    min_gap = 60 # 60mins

    free = []
    last_end = work_start

    time_slots.each do |start_s, end_s|
      #  ealy return if any last_end >=gte end of work hour
      break if last_end >= work_end

      sh, sm = start_s.split(':').map(&:to_i)
      eh, em = end_s.split(':').map(&:to_i)

      start_total = sh * 60 + sm
      end_total   = [eh * 60 + em, work_end].min

      gap = start_total - last_end
      free << [last_end / 60, last_end % 60, start_total / 60, start_total % 60] if gap >= min_gap
      last_end = [last_end, end_total].max
    end

    # add the last free block if we still have >= 60mins before the end of work hour
    free << [last_end / 60, last_end % 60, work_end / 60, work_end % 60] if work_end - last_end >= min_gap

    free
  end

  # Expand free slots back to full-day timestamps
  # @param date_str [String] A plain string like "2021-03-03"
  # @param free_blocks [Array] The free blocks of ≥60mins inside 08:00–17:00
  # @return [Array] The full-day timestamps
  # @example
  #   free_blocks_to_iso_8601("2021-03-03", [[8, 0, 17, 0]])
  #   # => [["2021-03-03T08:00:00+00:00", "2021-03-03T17:00:00+00:00"]]
  def self.free_blocks_to_iso_8601(date_str, free_blocks)
    free_blocks.map do |sh, sm, eh, em|
      [
        "#{date_str}T#{format('%02d', sh)}:#{format('%02d', sm)}:00+00:00",
        "#{date_str}T#{format('%02d', eh)}:#{format('%02d', em)}:00+00:00"
      ]
    end
  end
end
