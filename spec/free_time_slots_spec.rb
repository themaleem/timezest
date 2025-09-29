# spec/timezest_free_slots_spec.rb
require 'rspec'
# require 'webmock/rspec'

require_relative '../lib/free_time_slots'

RSpec.describe FreeTimeSlots do
  # let(:date) { '2021-03-03' }

  describe '.normalize_booked_slots' do
    it 'extracts only HH:MM and preserves order' do
      time_slots = [
        { 'startTime' => '2021-03-03T08:30:00', 'endTime' => '2021-03-03T09:30:00' },
        { 'startTime' => '2021-03-03T10:00:00', 'endTime' => '2021-03-03T10:30:00' }
      ]
      expect(FreeTimeSlots.normalize_booked_slots(time_slots))
        .to eq([['08:30', '09:30'], ['10:00', '10:30']])
    end

    it 'raises if slots is not an array' do
      expect { FreeTimeSlots.normalize_booked_slots('bad') }
        .to raise_error(StandardError)
    end

    it 'raises if a slot is missing keys' do
      bad = [{ 'startTime' => '2021-03-03T08:00' }]
      expect { FreeTimeSlots.normalize_booked_slots(bad) }
        .to raise_error(StandardError, /Missing/)
    end
  end

  describe '.free_blocks' do
    it 'finds simple gaps ≥60 minutes' do
      slots = [['09:00', '09:30'], ['12:00', '13:00']]
      result = FreeTimeSlots.free_blocks(slots)
      expect(result).to eq([
                             [8, 0, 9, 0],
                             [9, 30, 12, 0],
                             [13, 0, 17, 0]
                           ])
    end

    it 'handles overlapping bookings without false gaps' do
      slots = [['09:00', '11:00'], ['10:30', '12:00']]
      result = FreeTimeSlots.free_blocks(slots)
      expect(result).to eq([[8, 0, 9, 0], [12, 0, 17, 0]])
    end

    it 'clamps meeting that ends after 17:00' do
      slots = [['16:00', '18:00']]
      expect(FreeTimeSlots.free_blocks(slots))
        .to eq([[8, 0, 16, 0]])
    end

    it 'returns full workday if no bookings' do
      expect(FreeTimeSlots.free_blocks([]))
        .to eq([[8, 0, 17, 0]])
    end

    it 'accepts exact 60-minute gaps' do
      slots = [['09:00', '16:00']]
      expect(FreeTimeSlots.free_blocks(slots))
        .to eq([[8, 0, 9, 0], [16, 0, 17, 0]])
    end
  end

  describe '.free_blocks_to_iso_8601' do
    it 'formats date and zero-pads hours/minutes' do
      free = [[8, 0, 9, 0], [13, 5, 14, 10]]
      expect(FreeTimeSlots.free_blocks_to_iso_8601('2021-03-03', free))
        .to eq([
                 ['2021-03-03T08:00:00+00:00', '2021-03-03T09:00:00+00:00'],
                 ['2021-03-03T13:05:00+00:00', '2021-03-03T14:10:00+00:00']
               ])
    end
  end

  describe 'integration' do
    it 'produces expected ISO-like intervals end-to-end' do
      booked_slots = [
        { 'startTime' => '2021-03-03T09:00:00', 'endTime' => '2021-03-03T09:30:00' },
        { 'startTime' => '2021-03-03T12:00:00', 'endTime' => '2021-03-03T13:00:00' }
      ]
      norm = FreeTimeSlots.normalize_booked_slots(booked_slots)
      free = FreeTimeSlots.free_blocks(norm)
      result = FreeTimeSlots.free_blocks_to_iso_8601('2021-03-03', free)
      expect(result).to eq([
                             ['2021-03-03T08:00:00+00:00', '2021-03-03T09:00:00+00:00'],
                             ['2021-03-03T09:30:00+00:00', '2021-03-03T12:00:00+00:00'],
                             ['2021-03-03T13:00:00+00:00', '2021-03-03T17:00:00+00:00']
                           ])
    end

    it 'on empty list' do
      booked_slots = []
      norm = FreeTimeSlots.normalize_booked_slots(booked_slots)
      free = FreeTimeSlots.free_blocks(norm)
      result = FreeTimeSlots.free_blocks_to_iso_8601('2021-03-03', free)
      expect(result).to eq([
                             ['2021-03-03T08:00:00+00:00', '2021-03-03T17:00:00+00:00']
                           ])
    end
  end
end
