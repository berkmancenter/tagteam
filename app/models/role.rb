# frozen_string_literal: true
class Role < ApplicationRecord
  acts_as_authorization_role join_table_name: :roles_users
  include ApiSerializable

  api_accessible :default do |t|
    t.add :id
    t.add :name
    t.add :authorizable_type
    t.add :authorizable_id
  end

  validates :name, presence: true

  def self.title
    'Role'
  end
end
