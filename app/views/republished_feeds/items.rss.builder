xml.instruct! :xml, :version => "1.0" 
xml.rss(
    :version => '2.0',
    'xmlns:content' => 'http://purl.org/rss/1.0/modules/content/',
    'xmlns:dc' => 'http://purl.org/dc/elements/1.1/'
) do
    xml.channel do
        xml.title @republished_feed.title
        xml.description strip_tags(@republished_feed.description)
        xml.link hub_republished_feed_url(@hub,@republished_feed)
        xml.generator Tagteam::Application.config.rss_generator

        unless @republished_feed.item_search.nil?
            @republished_feed.item_search.results.each do |item|
                xml.item do
                    xml.title item.title
                    unless item.description.blank?
                        xml.description strip_tags(item.description)
                    end
                    unless item.content.blank?
                        xml.tag!('content:encoded', item.content)
                    end
                    unless item.date_published.blank?
                        xml.pubDate item.date_published.to_fs(:rfc822)
                    end
                    xml.link item.url if valid_url?(item.url)
                    xml.guid item.guid if valid_url?(item.guid)
                    xml.author item.authors if valid_email?(item.authors)
                    item.all_tags_on(@republished_feed.hub.tagging_key).each do|tag|
                        xml.category (@republished_feed.hub.tag_prefix.blank?) ? tag.name : tag.name_prefixed_with(@republished_feed.hub.tag_prefix)
                    end
                    unless item.rights.blank?
                        xml.tag!('dc:rights', item.rights)
                    end
                    unless item.contributors.blank?
                        xml.tag!('dc:contributor', item.contributors)
                    end
                end
            end
        end
    end
end
