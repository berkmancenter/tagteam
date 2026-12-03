# frozen_string_literal: true

# Renders records that include ApiSerializable as JSON, JSONP or XML:
#
#   render_for_api :default, json: @hubs
#   render_for_api :default, xml: @hubs, root: :hubs
#
# JSON responses are wrapped in a root node named after the model
# ({"hubs": [...]}). When the request has a +callback+ parameter, JSON is
# returned as a JSONP call: callback({...}, 200).
module ApiRendering
  extend ActiveSupport::Concern

  JSONP_CALLBACK = /\A[A-Za-z_$][\w$.]*\z/

  def render_for_api(template, options)
    options = options.dup
    format = %i[json xml].find { |candidate| options.key?(candidate) }
    resource = options.delete(format)
    root = api_root_name(resource, options.delete(:root), format)
    payload = ApiSerializable.serialize(resource, template)

    if format == :xml
      render options.merge(xml: payload, root: root)
    elsif params[:callback].to_s.match?(JSONP_CALLBACK)
      status = Rack::Utils.status_code(options[:status] || :ok)
      render options.merge(
        body: "#{params[:callback]}(#{{ root => payload }.to_json}, #{status})",
        content_type: Mime[:js]
      )
    else
      render options.merge(json: { root => payload })
    end
  end

  private

  def api_root_name(resource, explicit_root, format)
    collection = resource.is_a?(Array) || resource.is_a?(ActiveRecord::Relation)

    name =
      if explicit_root
        explicit_root.to_s
      elsif resource.respond_to?(:model_name)
        resource.model_name.to_s
      elsif collection && resource.first.respond_to?(:model_name)
        resource.first.model_name.to_s
      else
        'record'
      end

    name = name.underscore.tr('/', '_')
    name = name.pluralize if collection
    name = name.dasherize if format == :xml
    name
  end
end
