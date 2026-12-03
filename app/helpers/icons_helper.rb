# frozen_string_literal: true

# Font Awesome icons. The icon font and its styles are in
# vendor/assets/stylesheets/fontawesome.
module IconsHelper
  # Icons of the "brands" style. All others are of the "solid" style.
  BRAND_ICONS = %w[facebook square-facebook twitter x-twitter].freeze

  # Renders an icon, with a text next to it if one is given.
  #
  #   fa_icon 'bolt'
  #   fa_icon 'bolt', text: 'TagTeam'
  #   fa_icon 'spinner', class: 'fa-spin', id: 'spinner'
  #
  # +name+ is the name of the icon without its "fa-" prefix. Any other option
  # becomes an attribute of the icon.
  def fa_icon(name, options = {})
    options = options.symbolize_keys
    text = options.delete(:text)
    right = options.delete(:right)
    style = BRAND_ICONS.include?(name.to_s) ? 'fa-brands' : nil
    classes = ['fa', style, "fa-#{name}", options.delete(:class)].compact.join(' ')

    icon = content_tag(:i, nil, options.merge(class: classes))
    return icon if text.blank?

    safe_join(right ? [text, icon] : [icon, text], ' ')
  end
end
