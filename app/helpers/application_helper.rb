# frozen_string_literal: true

module ApplicationHelper
  def protocol_resolver
    if Rails.env == 'production' && Tagteam::Application.config.ssl_for_user_accounts == true
      'https'
    else
      'http'
    end
  end

  def documentation(match_key, title = match_key, label_type = 'help')
    doc_object = Documentation.find_or_initialize_by(match_key: match_key)
    if doc_object.new_record?
      doc_object.title = title || match_key
      doc_object.save
    end
    if doc_object.description.present? || (current_user&.is?(%i[superadmin documentation_admin]))
      if label_type == 'help'
        link_to(
          raw(fa_icon('circle-question')),
          documentation_path(doc_object),
          class: 'doc-control dialog-show',
          title: doc_object.title
        )
      end
    end
  end

  def page_title(tag = nil)
    if tag.present?
      "TagTeam :: Tag Library for #{tag}"
    elsif breadcrumbs.items.length == 1
      'TagTeam'
    else
      "TagTeam :: #{breadcrumbs.items.map(&:text).reject { |text| text == 'Home' }.reverse.join(' - ')}"
    end
  end

  def insert_social_links(url, options = {})
    options.merge!(rel: 'nofollow', target: '_blank', class: 'share_icon twitter')
    output = []
    Tagteam::Application.config.social_links.each do |social_network|
      # Networks that no longer exist may still be listed in the configuration.
      helper = "#{social_network}_share_link"
      output << send(helper, url, options) if respond_to?(helper)
    end
    "<li>#{output.join('</li><li>')}</li>"
  end

  def twitter_share_link(url, options = {})
    link_to "https://twitter.com/intent/tweet?url=#{CGI.escape(url)}", options do
      fa_icon 'twitter', text: 'Share on Twitter'
    end
  end

  def facebook_share_link(url, options = {})
    link_to "https://www.facebook.com/sharer.php?u=#{CGI.escape(url)}", options do
      fa_icon 'square-facebook', text: 'Share on Facebook'
    end
  end

  # A link of the main navigation, marked as active on the page it leads to.
  def nav_link_to(name, path)
    current = current_page?(path)
    link_to name, path, class: ['nav-link', ('active' if current)], aria: { current: ('page' if current) }
  end

  def use_breadcrumbs?
    blacklist = [%w[hubs home], %w[hubs new]]
    !(blacklist.include? [controller_name, action_name])
  end

  def show_liblab?
    whitelist = [%w[hubs home]]
    whitelist.include? [controller_name, action_name]
  end
end
