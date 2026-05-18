module Authenticatable
  extend ActiveSupport::Concern

  # Lee `Authorization: Bearer <token>`, valida el JWT y expone `current_user`.
  # Para proteger un controller, agrega: `before_action :authenticate_user!`
  def authenticate_user!
    render_unauthorized("Missing token") and return unless bearer_token

    payload = Auth::JsonWebToken.decode(bearer_token)
    @current_user = User.find_by(id: payload[:sub])
    render_unauthorized("Invalid token") unless @current_user
  rescue Auth::JsonWebToken::DecodeError => e
    render_unauthorized(e.message)
  end

  def current_user
    @current_user
  end

  private

  def bearer_token
    header = request.headers["Authorization"].to_s
    header.start_with?("Bearer ") ? header.split(" ", 2).last : nil
  end

  def render_unauthorized(message)
    render status: :unauthorized,
           json: { error: { message: message, details: [] } }
  end
end
