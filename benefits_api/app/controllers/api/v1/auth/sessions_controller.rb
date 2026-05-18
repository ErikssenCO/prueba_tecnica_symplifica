module Api
  module V1
    module Auth
      class SessionsController < ApplicationController
        def create
          user = User.find_by(email: login_params[:email].to_s.strip.downcase)

          if user&.authenticate(login_params[:password])
            token = ::Auth::JsonWebToken.encode({ sub: user.id })
            render json: { token: token, user: UserSerializer.render(user) }
          else
            render status: :unauthorized,
                   json: { error: { message: "Invalid email or password", details: [] } }
          end
        end

        private

        def login_params
          params.require(:auth).permit(:email, :password)
        end
      end
    end
  end
end
