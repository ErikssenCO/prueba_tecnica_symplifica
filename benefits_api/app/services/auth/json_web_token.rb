module Auth
  # Wrapper sobre la gema `jwt`. Firma con HS256 y `secret_key_base`.
  # No usamos credentials.jwt_secret para no acoplarse a un secreto extra:
  # cualquier deploy de Rails ya tiene secret_key_base configurado.
  module JsonWebToken
    module_function

    ALGORITHM    = "HS256".freeze
    DEFAULT_EXP  = 24.hours

    class DecodeError < StandardError; end

    # Recibe el payload como hash explícito ({sub: 1}) para no chocar con
    # la separación estricta de kwargs en Ruby 3.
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
      # En Rails 8, Rails.application.secret_key_base espera un arg; usamos la
      # API de credentials con fallback a ENV para entornos sin credentials.
      Rails.application.credentials.secret_key_base ||
        ENV["SECRET_KEY_BASE"] ||
        Rails.application.config.secret_key_base
    end
  end
end
