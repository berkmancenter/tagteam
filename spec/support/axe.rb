# frozen_string_literal: true

# Accessibility checks with axe-core, which is vendored in spec/support/axe/
# and run inside the page by a JavaScript-enabled feature spec:
#
#   expect(page).to be_accessible
#   expect(page).to be_accessible.within('.ui-dialog')
#   expect(page).to be_accessible.skipping('color-contrast')
#
# The examples that do this are tagged :accessibility: `rspec --tag
# accessibility` runs only them, `rspec --tag ~accessibility` everything else.
#
# AXE_REPORT=path/to/file.jsonl appends what each check found, one JSON
# document per line, for sorting the findings of a whole run.
module AxeAudit
  SOURCE = Rails.root.join('spec/support/axe/axe.min.js')

  # WCAG 2.0, 2.1 and 2.2, levels A and AA.
  TAGS = %w[wcag2a wcag2aa wcag21a wcag21aa wcag22aa].freeze

  # How long axe may take to check one page, in seconds.
  TIMEOUT = 60

  Violation = Struct.new(:id, :impact, :help, :help_url, :nodes, keyword_init: true)
  Node = Struct.new(:target, :html, :summary, keyword_init: true)

  class Error < StandardError; end

  class << self
    # The violations axe finds in the page, or in the part of it matched by
    # the CSS selector +within+. +skip+ lists ids of rules to leave out.
    def violations(page, within: nil, skip: [], tags: TAGS)
      inject(page)
      page.execute_script(<<~JS, within, { 'tags' => tags, 'skip' => Array(skip).map(&:to_s) })
        window.__axeAudit = null;
        (function (selector, settings) {
          var rules = {};
          settings.skip.forEach(function (id) { rules[id] = { enabled: false }; });
          var options = { runOnly: { type: 'tag', values: settings.tags }, rules: rules, resultTypes: ['violations'] };
          axe.run(selector || document, options).then(function (results) {
            window.__axeAudit = {
              violations: results.violations.map(function (violation) {
                return {
                  id: violation.id,
                  impact: violation.impact,
                  help: violation.help,
                  help_url: violation.helpUrl,
                  nodes: violation.nodes.map(function (node) {
                    return { target: node.target.join(' '), html: node.html, summary: node.failureSummary };
                  })
                };
              })
            };
          }, function (error) {
            window.__axeAudit = { error: String(error) };
          });
        })(arguments[0], arguments[1]);
      JS

      result = wait_for_result(page)
      raise Error, "axe could not check #{location(page)}: #{result['error']}" if result['error']

      found = result['violations'].map { |violation| build(violation) }
      log(page, within, found)
      found
    end

    def report(page, found)
      total = found.sum { |violation| violation.nodes.size }
      lines = ["#{found.size} accessibility #{'rule'.pluralize(found.size)} broken by #{total} " \
               "#{'element'.pluralize(total)} on #{location(page)}:"]
      found.each do |violation|
        lines << "  #{violation.id} (#{violation.impact}): #{violation.help} [#{violation.help_url}]"
        violation.nodes.first(5).each do |node|
          lines << "    #{node.target}"
          lines << "      #{node.html.to_s.squish.truncate(160)}"
          node.summary.to_s.lines.map(&:strip).reject(&:empty?).each { |line| lines << "      #{line}" }
        end
        lines << "    ... and #{violation.nodes.size - 5} more" if violation.nodes.size > 5
      end
      lines.join("\n")
    end

    private

    # The path and query string of the page being checked.
    def location(page)
      URI.parse(page.current_url).request_uri
    rescue URI::InvalidURIError
      page.current_url
    end

    def inject(page)
      return if page.evaluate_script("typeof window.axe === 'object' && typeof window.axe.run === 'function'")

      page.execute_script(SOURCE.read)
    end

    def wait_for_result(page)
      deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + TIMEOUT
      loop do
        result = page.evaluate_script('window.__axeAudit')
        return result if result
        raise Error, "axe did not finish checking #{location(page)} in #{TIMEOUT} seconds" if
          Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline

        sleep 0.1
      end
    end

    def build(violation)
      Violation.new(
        id: violation['id'],
        impact: violation['impact'],
        help: violation['help'],
        help_url: violation['help_url'],
        nodes: violation['nodes'].map do |node|
          Node.new(target: node['target'], html: node['html'], summary: node['summary'])
        end
      )
    end

    def log(page, within, found)
      path = ENV['AXE_REPORT']
      return if path.blank?

      entry = {
        path: location(page),
        within: within,
        violations: found.map { |violation| violation.to_h.merge(nodes: violation.nodes.map(&:to_h)) }
      }
      File.open(path, 'a') { |file| file.puts(entry.to_json) }
    end
  end
end

RSpec::Matchers.define :be_accessible do
  chain(:within) { |selector| @within = selector }
  chain(:skipping) { |*rules| @skip = rules.flatten }

  match do |page|
    @found = AxeAudit.violations(page, within: @within, skip: @skip || [])
    @found.empty?
  end

  failure_message { |page| AxeAudit.report(page, @found) }
  failure_message_when_negated { 'expected axe to find accessibility violations, but it found none' }
  description { 'be accessible (axe-core, WCAG 2.x A and AA)' }
end
