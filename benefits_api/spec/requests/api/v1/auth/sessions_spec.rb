require 'rails_helper'

RSpec.describe "POST /api/v1/auth/login", type: :request do
  let!(:user) { create(:user, email: "jane@example.com", password: "password123") }

  context "with valid credentials" do
    it "returns a JWT and the serialized user" do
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

    it "accepts email with different casing and whitespace" do
      post "/api/v1/auth/login",
           params: { auth: { email: "  JANE@example.com  ", password: "password123" } },
           as: :json

      expect(response).to have_http_status(:ok)
    end
  end

  context "with invalid credentials" do
    it "responds 401 when the password does not match" do
      post "/api/v1/auth/login",
           params: { auth: { email: "jane@example.com", password: "wrong" } },
           as: :json

      expect(response).to have_http_status(:unauthorized)
      expect(response.parsed_body.dig("error", "message")).to eq("Invalid email or password")
    end

    it "responds 401 when the email does not exist (same generic message)" do
      post "/api/v1/auth/login",
           params: { auth: { email: "ghost@example.com", password: "whatever" } },
           as: :json

      expect(response).to have_http_status(:unauthorized)
      expect(response.parsed_body.dig("error", "message")).to eq("Invalid email or password")
    end
  end

  context "with malformed payload" do
    it "responds 400 when the :auth wrapper is missing" do
      post "/api/v1/auth/login", params: { email: "x", password: "y" }, as: :json
      expect(response).to have_http_status(:bad_request)
    end
  end
end
