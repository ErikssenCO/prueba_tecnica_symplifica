FactoryBot.define do
  factory :benefit do
    employee_id { Faker::Number.between(from: 1, to: 1_000_000) }
    name        { Faker::Commerce.product_name }
    value       { Faker::Number.decimal(l_digits: 5, r_digits: 2) }
  end
end
