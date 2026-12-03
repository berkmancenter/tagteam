# Settings for the Solr instance bundled with the sunspot_solr gem.
#
# The gem's own solr.in.sh asks for the CMS garbage collector, which was
# removed in Java 14, so that Solr no longer starts on a current JVM. Point
# the SOLR_INCLUDE environment variable at this file to use these settings
# instead (lib/tasks/solr.rake does that for the sunspot:solr:* rake tasks).

SOLR_HEAP="512m"

# Let the JVM choose its garbage collector.
GC_TUNE=""

ENABLE_REMOTE_JMX_OPTS="false"

# The start script hard-codes -Xss256k, which is below the minimum thread
# stack size on some platforms (e.g. arm64). A later -Xss takes precedence.
SOLR_OPTS="$SOLR_OPTS -Xss1m"
