# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ApiSerializable do
  let(:author_class) do
    Class.new do
      include ApiSerializable

      attr_reader :name

      def initialize(name)
        @name = name
      end

      api_accessible :default do |template|
        template.add :name
      end

      api_accessible :full do |template|
        template.add :name
        template.add :initial, as: :short_name
      end

      def initial
        name[0]
      end
    end
  end

  let(:book_class) do
    Class.new do
      include ApiSerializable

      attr_reader :title, :authors, :editor, :details

      def initialize(title, authors:, editor: nil, details: {})
        @title = title
        @authors = authors
        @editor = editor
        @details = details
      end

      api_accessible :default do |template|
        template.add :title
        template.add :authors, as: :written_by
        template.add :editor
        template.add :details
      end
    end
  end

  let(:author) { author_class.new('Ada') }

  describe '#as_api_response' do
    it 'returns the fields of the template, in the order they were added' do
      expect(author.as_api_response(:full).to_a).to eq([[:name, 'Ada'], [:short_name, 'A']])
    end

    it 'keeps the templates apart' do
      expect(author.as_api_response(:default)).to eq(name: 'Ada')
    end

    it 'accepts the name of the template as a string' do
      expect(author.as_api_response('default')).to eq(name: 'Ada')
    end

    it 'renders records and collections of records with the template of the same name' do
      book = book_class.new('Notes', authors: [author, author_class.new('Charles')], editor: author)

      expect(book.as_api_response(:default)).to eq(
        title: 'Notes',
        written_by: [{ name: 'Ada' }, { name: 'Charles' }],
        editor: { name: 'Ada' },
        details: {}
      )
    end

    it 'leaves hashes and other values as they are' do
      book = book_class.new('Notes', authors: [], details: { pages: 12, tags: %w[a b] })

      expect(book.as_api_response(:default)).to include(details: { pages: 12, tags: %w[a b] }, editor: nil)
    end

    it 'raises for a template the class does not have' do
      expect { author.as_api_response(:missing) }.to raise_error(
        ApiSerializable::TemplateNotFoundError, /API template :missing was not found for model/
      )
    end
  end

  describe '.api_accessible' do
    it 'is inherited, and a subclass can add templates without changing its parent' do
      subclass = Class.new(author_class) do
        api_accessible :short do |template|
          template.add :initial
        end
      end

      expect(subclass.new('Ada').as_api_response(:default)).to eq(name: 'Ada')
      expect(subclass.new('Ada').as_api_response(:short)).to eq(initial: 'A')
      expect(author_class.api_templates.keys).to contain_exactly(:default, :full)
    end
  end

  describe '.serialize' do
    it 'serializes a record' do
      expect(described_class.serialize(author, :default)).to eq(name: 'Ada')
    end

    it 'serializes every record of a collection' do
      expect(described_class.serialize([author, author], :default)).to eq([{ name: 'Ada' }, { name: 'Ada' }])
    end

    it 'returns anything else unchanged' do
      expect(described_class.serialize('text', :default)).to eq('text')
      expect(described_class.serialize({ key: author }, :default)).to eq(key: author)
      expect(described_class.serialize(nil, :default)).to be_nil
    end
  end

  describe 'the models of the application' do
    it 'expose a hub through its default template' do
      hub = create(:hub, title: 'A hub', description: 'About it')

      expect(hub.as_api_response(:default)).to eq(
        id: hub.id, title: 'A hub', description: 'About it', created_at: hub.created_at, updated_at: hub.updated_at
      )
    end
  end
end
