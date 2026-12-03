
# frozen_string_literal: true
['djcp_code.rss', 'djcp.rss', 'doc.atom', 'djcp_delicious.rss', 'oa.africa.rss'].each do |rss_file|
  puts "Feed is: #{rss_file}"
  file = File.read("public/_tests/#{rss_file}")
  feed = FeedParser.parse(file)

  puts feed.class.to_s
end
