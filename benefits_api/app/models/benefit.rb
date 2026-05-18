class Benefit < ApplicationRecord
  include Discard::Model

  validates :employee_id, presence: true, numericality: { only_integer: true, greater_than: 0 }
  validates :name,        presence: true
  validates :value,       presence: true, numericality: { greater_than_or_equal_to: 0 }
end
