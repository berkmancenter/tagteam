FROM ruby:4.0.10

# nodejs: JavaScript runtime for the asset pipeline (replaces therubyracer)
# chromium: headless browser for feature specs (replaces PhantomJS)
# default-jre-headless: runs the Solr instance bundled with sunspot_solr
RUN apt-get update -qq && \
    apt-get install -y --no-install-recommends \
      build-essential git bash tzdata \
      libpq-dev postgresql-client libyaml-dev \
      nodejs chromium default-jre-headless && \
    rm -rf /var/lib/apt/lists/*

RUN mkdir /app
WORKDIR /app

COPY . /app

CMD ["/bin/bash", "docker/start_dev.sh"]
