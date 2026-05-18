class User < ApplicationRecord
  has_secure_password

  EMAIL_REGEX = URI::MailTo::EMAIL_REGEXP

  normalizes :email, with: ->(value) { value.to_s.strip.downcase }

  validates :email,
            presence: true,
            format: { with: EMAIL_REGEX },
            uniqueness: { case_sensitive: false }
  validates :name,     presence: true
  validates :password, length: { minimum: 8 }, allow_nil: true
end
