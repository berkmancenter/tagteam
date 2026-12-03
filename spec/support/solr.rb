# frozen_string_literal: true

require 'vcr'

# Searching is stubbed in the specs (spec/support/sunspot.rb). Examples tagged
# :solr use a real Solr instead, to check the queries of the application
# against the schema in solr/conf.
#
# They run when SOLR_TEST_URL is set to the URL of a core made from solr/conf,
# for example http://localhost:8983/solr/tagteam_test, and are left out of the
# run otherwise. Every example starts by deleting all documents in that core:
# never point it at an index that is worth keeping.
module SolrSupport
  class << self
    def url
      ENV['SOLR_TEST_URL'].presence
    end

    def session
      @session ||= begin
        config = Sunspot::Configuration.build
        config.solr.url = url
        Sunspot::SessionProxy::ThreadLocalSessionProxy.new(config)
      end
    end
  end

  # Makes records that were saved outside of a request searchable.
  def index(*records)
    Sunspot.index!(records.flatten)
  end
end

# Requests to that Solr are real ones: nothing to record or to play back.
VCR.configure do |config|
  config.ignore_request { |request| SolrSupport.url && request.uri.start_with?(SolrSupport.url) }
end

RSpec.configure do |config|
  config.filter_run_excluding solr: true unless SolrSupport.url

  config.include SolrSupport, :solr

  config.around(:each, :solr) do |example|
    stubbed_session = Sunspot.session
    Sunspot.session = SolrSupport.session
    begin
      Sunspot.remove_all!
      example.run
    ensure
      Sunspot.session = stubbed_session
    end
  end
end
