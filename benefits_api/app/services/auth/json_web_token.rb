module Auth
  module JsonWebToken
    module_function

    ALGORITHM    = "HS256".freeze
    DEFAULT_EXP  = 24.hours

    class DecodeError < StandardError; end

    def encode(payload, exp: DEFAULT_EXP.from_now)
      data = payload.merge(exp: exp.to_i)
      JWT.encode(data, secret_key, ALGORITHM)
    end

    def decode(token)
      decoded, _header = JWT.decode(token, secret_key, true, algorithm: ALGORITHM)
      HashWithIndifferentAccess.new(decoded)
    rescue JWT::DecodeError => e
      raise DecodeError, e.message
    end

    def secret_key
      Rails.application.credentials.secret_key_base ||
        ENV["SECRET_KEY_BASE"] ||
        Rails.application.config.secret_key_base
    end
  end
end
