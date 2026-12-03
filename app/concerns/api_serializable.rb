# frozen_string_literal: true

# Declares which attributes of a model are exposed through the JSON and XML
# API, in one or more named templates:
#
#   class Feed < ApplicationRecord
#     include ApiSerializable
#
#     api_accessible :default do |t|
#       t.add :id
#       t.add :display_title, as: :title
#     end
#   end
#
#   feed.as_api_response(:default) # => { id: 1, title: 'A feed' }
#
# Values that are themselves serializable (records, or collections of them)
# are rendered with the template of the same name.
module ApiSerializable
  extend ActiveSupport::Concern

  class TemplateNotFoundError < StandardError; end

  # The fields of one template, in the order they were added. Maps the name a
  # field has in the output to the method that provides its value.
  class Template
    attr_reader :fields

    def initialize
      @fields = {}
    end

    def add(method_name, as: method_name)
      fields[as.to_sym] = method_name.to_sym
    end
  end

  # Serializes a record, a collection of records, or returns any other value
  # unchanged.
  def self.serialize(value, template)
    if value.respond_to?(:as_api_response)
      value.as_api_response(template)
    elsif value.is_a?(Enumerable) && !value.is_a?(Hash)
      value.map { |item| serialize(item, template) }
    else
      value
    end
  end

  included do
    class_attribute :api_templates, instance_writer: false, default: {}
  end

  class_methods do
    def api_accessible(name)
      template = Template.new
      yield template
      self.api_templates = api_templates.merge(name.to_sym => template)
    end
  end

  def as_api_response(template_name, _options = {})
    template = api_templates.fetch(template_name.to_sym) do
      raise TemplateNotFoundError, "API template :#{template_name} was not found for model #{self.class}"
    end

    template.fields.transform_values do |method_name|
      ApiSerializable.serialize(public_send(method_name), template_name)
    end
  end
end
