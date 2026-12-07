# Creates or updates an App Store Connect In-App Event from a folder:
#   event.json  setup (reference name, badge, purpose, priority, deep link, schedule, image names)
#   copy.json   localized name / short / long per locale
#   <locale>/   the EVENT_CARD and EVENT_DETAILS_PAGE images named in event.json
#
# usage: ruby fastlane/app_event.rb <event_dir> [--apply] [--submit]
#   (no flag)  dry run: validates everything and prints what would change; read-only
#   --apply    creates or updates the event as a DRAFT (localizations, images); never submits
#   --submit   after --apply, adds the event to a new review submission and submits it
#
# Idempotent: the event is found by referenceName; fields and localizations are patched
# only when they differ, and an image is replaced only when its MD5 changed. Auth uses
# the shared key in ~/.appstoreconnect/private_keys/asc_api_key.json (see Fastfile).
# fastlane's spaceship has no app-event models, so this talks to the API directly.
require "spaceship"
require "json"
require "net/http"
require "digest"
require "time"

BUNDLE_ID = "com.uriphium.TianganDizhi"
API = "https://api.appstoreconnect.apple.com"
LIMITS = { "name" => 30, "short" => 50, "long" => 120 }
IMAGE_SIZES = { "EVENT_CARD" => [1920, 1080], "EVENT_DETAILS_PAGE" => [1080, 1920] }

args = ARGV.reject { |a| a.start_with?("--") }
abort("usage: ruby app_event.rb <event_dir> [--apply] [--submit]") unless args.size == 1
DIR = File.expand_path(args[0])
APPLY = ARGV.include?("--apply") || ARGV.include?("--submit")
SUBMIT = ARGV.include?("--submit")

# MARK: - API

c = JSON.parse(File.read(File.expand_path("~/.appstoreconnect/private_keys/asc_api_key.json")))
TOKEN = Spaceship::ConnectAPI::Token.create(key_id: c["key_id"], issuer_id: c["issuer_id"],
                                            key: c["key"], is_key_content_base64: c["is_key_content_base64"])

def api(method, path, body = nil)
  uri = URI(path.start_with?("http") ? path : API + path)
  req = Net::HTTP.const_get(method.capitalize).new(uri)
  req["Authorization"] = "Bearer #{TOKEN.text}"
  req["Content-Type"] = "application/json"
  req.body = JSON.generate(body) if body
  res = Net::HTTP.start(uri.host, uri.port, use_ssl: true) { |h| h.request(req) }
  data = res.body.to_s.empty? ? {} : JSON.parse(res.body)
  unless res.code.start_with?("2")
    errs = (data["errors"] || []).map { |e| "#{e['code']}: #{e['detail']}" }.join("; ")
    abort("#{method.upcase} #{uri.path} -> #{res.code} #{errs}")
  end
  data
end

def get_all(path)
  out = []
  url = path
  while url
    page = api(:get, url)
    out.concat(page["data"])
    url = page.dig("links", "next")
  end
  out
end

def change(label)
  if APPLY
    yield
    puts "  #{label}: done"
  else
    puts "  #{label}: would do"
  end
end

# MARK: - Read and validate the folder

event = JSON.parse(File.read(File.join(DIR, "event.json"), encoding: "UTF-8"))
copy = JSON.parse(File.read(File.join(DIR, "copy.json"), encoding: "UTF-8"))["locales"]
problems = []
copy.each do |loc, t|
  LIMITS.each { |k, max| problems << "#{loc} #{k} is #{t[k].to_s.length} chars (max #{max})" if t[k].to_s.empty? || t[k].length > max }
  event["images"].each do |type, file|
    path = File.join(DIR, loc, file)
    next problems << "#{loc} missing #{file}" unless File.file?(path)
    w, h = File.binread(path, 24)[16, 8].unpack("NN")
    problems << "#{loc}/#{file} is #{w}x#{h}, expected #{IMAGE_SIZES[type].join('x')}" unless [w, h] == IMAGE_SIZES[type]
  end
end
problems << "primaryLocale #{event['primaryLocale']} has no copy" unless copy.key?(event["primaryLocale"])
s = event["schedule"]
pub, start, stop = %w[publishStart eventStart eventEnd].map { |k| Time.iso8601(s[k]) }
problems << "publishStart must be before eventStart" unless pub <= start
problems << "publishStart is more than 14 days before eventStart" if start - pub > 14 * 86_400
problems << "event is longer than 31 days" if stop - start > 31 * 86_400
problems << "publishStart is in the past" if APPLY && pub < Time.now
abort("Not valid:\n- " + problems.join("\n- ")) unless problems.empty?

utc = ->(t) { t.utc.iso8601 }
puts "#{event['referenceName']}: #{copy.size} locales, publish #{utc[pub]}, event #{utc[start]} .. #{utc[stop]} (UTC)"
puts APPLY ? "Mode: apply#{SUBMIT ? ' + submit' : ''}" : "Mode: dry run (pass --apply to write)"

# MARK: - App and territories

app = api(:get, "/v1/apps?filter[bundleId]=#{BUNDLE_ID}")["data"].first or abort("app not found")
territories = s["territories"] == "ALL" ? get_all("/v1/territories?limit=200").map { |t| t["id"] } : s["territories"]
schedules = [{ territories: territories, publishStart: utc[pub], eventStart: utc[start], eventEnd: utc[stop] }]
attributes = {
  referenceName: event["referenceName"], badge: event["badge"], purpose: event["purpose"],
  priority: event["priority"], primaryLocale: event["primaryLocale"], deepLink: event["deepLink"],
  territorySchedules: schedules
}

# MARK: - Event

existing = get_all("/v1/apps/#{app['id']}/appEvents?limit=50")
  .find { |e| e["attributes"]["referenceName"] == event["referenceName"] && e["attributes"]["eventState"] != "ARCHIVED" }
if existing
  state = existing["attributes"]["eventState"]
  puts "Event #{existing['id']} exists (#{state})"
  unless %w[DRAFT REJECTED READY_FOR_REVIEW].include?(state)
    abort("It is #{state}; only DRAFT or REJECTED events are edited here. Change it in App Store Connect.")
  end
  cur = existing["attributes"]
  diff = attributes.reject do |k, v|
    k == :territorySchedules ? cur["territorySchedules"].to_a.map { |t| [t["territories"].to_a.sort, Time.iso8601(t["publishStart"]), Time.iso8601(t["eventStart"]), Time.iso8601(t["eventEnd"])] } ==
                                v.map { |t| [t[:territories].sort, Time.iso8601(t[:publishStart]), Time.iso8601(t[:eventStart]), Time.iso8601(t[:eventEnd])] }
                             : cur[k.to_s] == v
  end
  if diff.empty?
    puts "  event fields: up to date"
  else
    change("event fields #{diff.keys.join(', ')}") do
      api(:patch, "/v1/appEvents/#{existing['id']}", { data: { type: "appEvents", id: existing["id"], attributes: diff } })
    end
  end
  event_id = existing["id"]
else
  change("create event (#{territories.size} territories)") do
    event_id = api(:post, "/v1/appEvents", { data: { type: "appEvents", attributes: attributes,
                                                     relationships: { app: { data: { type: "apps", id: app["id"] } } } } })["data"]["id"]
  end
end

# MARK: - Localizations and images

locs = event_id ? get_all("/v1/appEvents/#{event_id}/localizations?limit=50") : []
copy.each do |loc, t|
  want = { name: t["name"], shortDescription: t["short"], longDescription: t["long"] }
  have = locs.find { |l| l["attributes"]["locale"] == loc }
  if have.nil?
    change("#{loc}: create localization") do
      have = api(:post, "/v1/appEventLocalizations", { data: { type: "appEventLocalizations", attributes: want.merge(locale: loc),
                                                               relationships: { appEvent: { data: { type: "appEvents", id: event_id } } } } })["data"]
    end
  elsif want.any? { |k, v| have["attributes"][k.to_s] != v }
    change("#{loc}: update text") do
      api(:patch, "/v1/appEventLocalizations/#{have['id']}", { data: { type: "appEventLocalizations", id: have["id"], attributes: want } })
    end
  else
    puts "  #{loc}: text up to date"
  end

  shots = have ? get_all("/v1/appEventLocalizations/#{have['id']}/appEventScreenshots") : []
  event["images"].each do |type, file|
    path = File.join(DIR, loc, file)
    bytes = File.binread(path)
    md5 = Digest::MD5.hexdigest(bytes)
    old = shots.find { |x| x["attributes"]["appEventAssetType"] == type }
    # The API doesn't return the checksum, so the uploaded file name carries an MD5 prefix;
    # name + size change whenever the image is rebuilt.
    # An upload that was never committed stays AWAITING_UPLOAD and must be replaced too.
    delivered = %w[UPLOAD_COMPLETE COMPLETE].include?(old&.dig("attributes", "assetDeliveryState", "state"))
    same = delivered && old["attributes"]["fileSize"] == bytes.bytesize && old["attributes"]["fileName"] == "#{md5[0, 8]}-#{file}"
    if same
      puts "  #{loc}: #{type} up to date"
      next
    end
    change("#{loc}: upload #{type}#{old ? ' (replace)' : ''}") do
      api(:delete, "/v1/appEventScreenshots/#{old['id']}") if old
      res = api(:post, "/v1/appEventScreenshots", { data: { type: "appEventScreenshots",
                                                           attributes: { fileName: "#{md5[0, 8]}-#{file}", fileSize: bytes.bytesize, appEventAssetType: type },
                                                           relationships: { appEventLocalization: { data: { type: "appEventLocalizations", id: have["id"] } } } } })["data"]
      res["attributes"]["uploadOperations"].each do |op|
        uri = URI(op["url"])
        req = Net::HTTP.const_get(op["method"].capitalize).new(uri)
        op["requestHeaders"].each { |h| req[h["name"]] = h["value"] }
        req.body = bytes.byteslice(op["offset"], op["length"])
        r = Net::HTTP.start(uri.host, uri.port, use_ssl: true) { |http| http.request(req) }
        abort("upload #{loc} #{type} -> #{r.code}") unless r.code.start_with?("2")
      end
      api(:patch, "/v1/appEventScreenshots/#{res['id']}", { data: { type: "appEventScreenshots", id: res["id"],
                                                                    attributes: { uploaded: true } } })
    end
  end
end
extra = locs.map { |l| l["attributes"]["locale"] } - copy.keys
puts "  ASC has localizations not in copy.json (left alone): #{extra.join(', ')}" unless extra.empty?

# MARK: - Read back

if APPLY && event_id
  e = api(:get, "/v1/appEvents/#{event_id}")["data"]["attributes"]
  puts "Read back: #{e['eventState']}, #{e['badge']}, #{e['territorySchedules'].to_a.first&.dig('territories')&.size} territories"
  get_all("/v1/appEvents/#{event_id}/localizations?limit=50").each do |l|
    st = get_all("/v1/appEventLocalizations/#{l['id']}/appEventScreenshots")
      .map { |x| "#{x['attributes']['appEventAssetType']}=#{x.dig('attributes', 'assetDeliveryState', 'state')}" }
    puts "  #{l['attributes']['locale']}: #{l['attributes']['name']} | #{st.join(', ')}"
  end
end

# MARK: - Submit

if SUBMIT
  open_subs = get_all("/v1/reviewSubmissions?filter[app]=#{app['id']}&filter[state]=READY_FOR_REVIEW,WAITING_FOR_REVIEW,IN_REVIEW,UNRESOLVED_ISSUES")
  abort("An open review submission exists (#{open_subs.map { |x| x['attributes']['state'] }.join(', ')}); submit the event in App Store Connect.") unless open_subs.empty?
  sub = api(:post, "/v1/reviewSubmissions", { data: { type: "reviewSubmissions", attributes: { platform: "IOS" },
                                                      relationships: { app: { data: { type: "apps", id: app["id"] } } } } })["data"]
  api(:post, "/v1/reviewSubmissionItems", { data: { type: "reviewSubmissionItems",
                                                   relationships: { reviewSubmission: { data: { type: "reviewSubmissions", id: sub["id"] } },
                                                                    appEvent: { data: { type: "appEvents", id: event_id } } } } })
  api(:patch, "/v1/reviewSubmissions/#{sub['id']}", { data: { type: "reviewSubmissions", id: sub["id"], attributes: { submitted: true } } })
  puts "Submitted for review (submission #{sub['id']})"
end
