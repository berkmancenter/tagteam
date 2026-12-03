# frozen_string_literal: true

# Writes config/tagteam.yml for a container: the settings of
# config/tagteam.yml.example, except those that have a variable in the
# environment named TAGTEAM_ and the setting in capitals:
#
#   TAGTEAM_HOSTNAME=tagteam.example.org
#   TAGTEAM_DEFAULT_ACTION_CACHE_TIME=600
#
# A value is read as YAML, so that numbers, booleans and lists can be given.

require 'yaml'

root = File.expand_path('../..', __dir__)
settings = YAML.load_file(File.join(root, 'config/tagteam.yml.example'))

ENV.each do |name, value|
  next unless name.start_with?('TAGTEAM_')

  setting = name.delete_prefix('TAGTEAM_').downcase
  abort "#{name}: config/tagteam.yml.example has no setting named #{setting}" unless settings.key?(setting)

  settings[setting] = YAML.safe_load(value)
end

File.write(File.join(root, 'config/tagteam.yml'), settings.to_yaml)
