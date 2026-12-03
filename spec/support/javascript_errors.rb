# frozen_string_literal: true

# Fails an example tagged :javascript_errors when a script on a page it
# visited raised an error. The errors are kept in the session storage of the
# browser, so they outlive the page they happened on.
module JavascriptErrors
  RECORDER = <<~JS
    (function () {
      function record(message) {
        try {
          var errors = JSON.parse(window.sessionStorage.getItem('javascriptErrors') || '[]');
          errors.push(message);
          window.sessionStorage.setItem('javascriptErrors', JSON.stringify(errors));
        } catch (error) {
          // No storage on this page (about:blank, for example).
        }
      }

      window.addEventListener('error', function (event) {
        if (event.message) {
          record(event.message + ' (' + event.filename + ':' + event.lineno + ') on ' + window.location.pathname);
        }
      });
      window.addEventListener('unhandledrejection', function (event) {
        record('Unhandled promise rejection: ' + event.reason + ' on ' + window.location.pathname);
      });
    })();
  JS

  def record_javascript_errors
    page.driver.browser.evaluate_on_new_document(RECORDER)
  end

  def javascript_errors
    JSON.parse(page.evaluate_script("window.sessionStorage.getItem('javascriptErrors')") || '[]')
  rescue Ferrum::Error, Capybara::NotSupportedByDriverError
    []
  end
end

RSpec.configure do |config|
  config.include JavascriptErrors, type: :feature

  config.before(:each, :javascript_errors) { record_javascript_errors }

  config.after(:each, :javascript_errors) do |example|
    next if example.exception

    errors = javascript_errors
    expect(errors).to be_empty, "JavaScript errors:\n  #{errors.join("\n  ")}"
  end
end
