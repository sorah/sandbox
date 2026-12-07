#!/usr/bin/env ruby
# Usage: ruby build.rb [session-catalog.json] [sessions.json]
# Writes artifact/data.json with the reserved and bookmarked sessions only.
require "json"
require "time"
require "fileutils"

catalog_path = ARGV.fetch(0, File.join(__dir__, "session-catalog.json"))
planner_path = ARGV.fetch(1, File.join(__dir__, "sessions.json"))
out_path = File.join(__dir__, "artifact", "data.json")

catalog = JSON.parse(File.read(catalog_path)).fetch("data").fetch("catalogData")
planner = JSON.parse(File.read(planner_path)).fetch("data").fetch("plannerData")

reserved = planner.fetch("reserved")
waitlisted = planner.fetch("waitlisted", [])
# Unlike the other lists, attended holds whole session objects.
attended = planner.fetch("attended", []).map { it.is_a?(Hash) ? it.fetch("sessionID") : it }
wanted = (planner.fetch("interests") + reserved + waitlisted + attended).uniq

by_id = catalog.fetch("session").to_h { [it.fetch("sessionID"), it] }

missing = wanted.reject { by_id.key?(it) }
warn "Not in catalog: #{missing.join(", ")}" unless missing.empty?

sessions = (wanted - missing).map do |id|
  s = by_id.fetch(id)
  st = s.fetch("sessionTime")
  {
    id:,
    code: s.fetch("abbreviation"),
    title: s.fetch("title"),
    type: s.fetch("type").strip,
    venue: s.fetch("Venue"),
    room: st.fetch("room"),
    date: st.fetch("date"),
    start: s.fetch("startTime"),
    end: s.fetch("endTime"),
    level: s["Session-Level"],
    speakers: s.fetch("speaker", []).map { it.fetch("fullName") },
    abstract: s["abstract"],
    status: case id
            when *reserved then "reserved"
            when *waitlisted then "waitlisted"
            else "bookmarked"
            end,
    attended: attended.include?(id),
  }
end

personal = planner.fetch("personal", []).map do |p|
  st = p.fetch("sessionTime")
  # re:Invent runs in December, when Las Vegas is on PST.
  start = Time.iso8601("#{st.fetch("date")}T#{st.fetch("time")}:00-08:00")
  {
    id: p.fetch("sessionID"),
    code: "",
    title: p.fetch("title"),
    type: "Personal",
    venue: "Personal",
    room: [p["description"], p["location"]].reject { it.nil? || it.empty? }.join(" · "),
    date: st.fetch("date"),
    start: start.to_i * 1000,
    end: (start + (st.fetch("length").to_i * 60)).to_i * 1000,
    level: nil,
    speakers: [],
    abstract: nil,
    status: "personal",
  }
end

sessions = (sessions + personal).sort_by { [it.fetch(:start), it.fetch(:code)] }

FileUtils.mkdir_p(File.dirname(out_path))
File.write(out_path, JSON.generate({
  snapshot: Time.at(catalog.fetch("cacheTimestamp").to_i).utc.iso8601,
  sessions:,
}))
puts "#{sessions.size} entries (#{sessions.count { it[:status] == "reserved" }} reserved, #{personal.size} personal) -> #{out_path}"
