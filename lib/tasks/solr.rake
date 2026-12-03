# frozen_string_literal: true

# The Solr start script bundled with sunspot_solr requests JVM options that
# current Java versions no longer accept. Make the sunspot:solr:* tasks use the
# settings in solr/solr.in.sh instead, unless the caller chose their own.
ENV['SOLR_INCLUDE'] ||= File.expand_path('../../solr/solr.in.sh', __dir__)
