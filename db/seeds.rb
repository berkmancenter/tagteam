# This file should contain all the record creation needed to seed the database with its default values.
# The data can then be loaded with the rake db:seed (or created alongside the db with db:setup).
#
# Examples:
#
#   cities = City.create([{ :name => 'Chicago' }, { :name => 'Copenhagen' }])
#   Mayor.create(:name => 'Daley', :city => cities.first)

#

require 'yaml'
require 'digest/md5'

# db/documentation.yml is written by `rake tagteam:dump_documentation`. Older
# dumps tag every entry as a serialized Documentation object, which current
# versions of Rails can no longer revive, so read the entries as plain hashes.
Documentation.destroy_all
yaml = File.read(Rails.root.join('db/documentation.yml'))
           .gsub('!ruby/object:Documentation', '')
docs = YAML.safe_load(yaml, permitted_classes: [Time])
docs.each do |doc|
  Documentation.new(doc['attributes'].except('id')).save
end
