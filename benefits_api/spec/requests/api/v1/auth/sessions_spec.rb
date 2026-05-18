require 'rails_helper'

RSpec.describe "POST /api/v1/auth/login", type: :request do
  let!(:user) { create(:user, email: "jane@example.com", password: "password123") }

  context "con credenciales válidas" do
    it "devuelve un JWT y el user serializado" do
      post "/api/v1/auth/login",
           params: { auth: { email: "jane@example.com", password: "password123" } },
           as: :json

      expect(response).to have_http_status(:ok)
      body = response.parsed_body
      expect(body["token"]).to be_present
      expect(body["user"]).to include("id" => user.id, "email" => "jane@example.com")
      expect(body["user"]).not_to have_key("password_digest")

      decoded = Auth::JsonWebToken.decode(body["token"])
      expect(decoded[:sub]).to eq(user.id)
    end

    it "acepta email con casing distinto y espacios" do
      post "/api/v1/auth/login",
           params: { auth: { email: "  JANE@example.com  ", password: "password123" } },
           as: :json

      expect(response).to have_http_status(:ok)
    end
  end

  context "con credenciales inválidas" do
    it "responde 401 cuando la contraseña no coincide" do
      post "/api/v1/auth/login",
           params: { auth: { email: "jane@example.com", password: "wrong" } },
           as: :json

      expect(response).to have_http_status(:unauthorized)
      expect(response.parsed_body.dig("error", "message")).to eq("Invalid email or password")
    end

    it "responde 401 cuando el email no existe (mismo mensaje genérico)" do
      post "/api/v1/auth/login",
           params: { auth: { email: "ghost@example.com", password: "whatever" } },
           as: :json

      expect(response).to have_http_status(:unauthorized)
      expect(response.parsed_body.dig("error", "message")).to eq("Invalid email or password")
    end
  end

  context "con payload mal formado" do
    it "responde 400 cuando falta el wrapper :auth" do
      post "/api/v1/auth/login", params: { email: "x", password: "y" }, as: :json
      expect(response).to have_http_status(:bad_request)
    end
  end
end
