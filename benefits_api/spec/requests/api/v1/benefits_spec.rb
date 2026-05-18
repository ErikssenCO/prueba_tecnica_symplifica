require "rails_helper"

RSpec.describe "Api::V1::Benefits", type: :request do
  let(:base) { ENV.fetch("EMPLOYEES_API_URL") }
  let(:employee) { { "id" => 1, "nombre" => "Ada", "cargo" => "Eng", "salario" => "5000000.00", "ciudad" => "Bogotá" } }
  let(:json) { JSON.parse(response.body) }

  before do
    Rails.cache.clear
    stub_request(:get, "#{base}/api/employees").to_return(
      status: 200, body: [employee].to_json, headers: { "Content-Type" => "application/json" }
    )
  end

  describe "GET /api/v1/benefits" do
    before do
      create(:benefit, employee_id: 1, name: "Active")
      create(:benefit, employee_id: 1, name: "Deleted").discard
    end

    it "by default returns only the kept ones" do
      get "/api/v1/benefits"
      expect(response).to have_http_status(:ok)
      expect(json.size).to eq(1)
      expect(json.first["name"]).to eq("Active")
    end

    it "include_discarded=true returns all" do
      get "/api/v1/benefits", params: { include_discarded: "true" }
      expect(json.size).to eq(2)
    end

    it "filters by employee_id" do
      create(:benefit, employee_id: 99, name: "Other")
      get "/api/v1/benefits", params: { employee_id: 99 }
      expect(json.map { |b| b["name"] }).to eq(["Other"])
    end
  end

  describe "GET /api/v1/benefits/:id" do
    let(:benefit)        { create(:benefit, employee_id: 1) }
    let(:nominatim_base) { ENV.fetch("NOMINATIM_BASE_URL") }
    let(:bogota_xml)     { Rails.root.join("spec/fixtures/nominatim/bogota.xml").read }

    it "200 with the resource and enriched employee (Nominatim XML)" do
      stub_request(:get, "#{nominatim_base}/search")
        .with(query: hash_including(q: "Bogotá", format: "xml"))
        .to_return(status: 200, body: bogota_xml)

      get "/api/v1/benefits/#{benefit.id}"

      expect(response).to have_http_status(:ok)
      expect(json["id"]).to eq(benefit.id)
      expect(json["employee"]).to include("nombre" => "Ada", "ciudad" => "Bogotá")
      expect(json["employee"]["location"]).to include("lat" => "4.6533326", "lon" => "-74.0836325")
    end

    it "embeds employee with location: null when Nominatim fails" do
      stub_request(:get, "#{nominatim_base}/search").with(query: hash_including({})).to_return(status: 500, body: "")
      get "/api/v1/benefits/#{benefit.id}"
      expect(response).to have_http_status(:ok)
      expect(json["employee"]["location"]).to be_nil
    end

    it "embeds employee: null when employees-api fails" do
      stub_request(:get, "#{base}/api/employees").to_return(status: 500, body: "{}")
      get "/api/v1/benefits/#{benefit.id}"
      expect(response).to have_http_status(:ok)
      expect(json).to have_key("employee")
      expect(json["employee"]).to be_nil
    end

    it "index does NOT include employee (only show enriches)" do
      benefit
      get "/api/v1/benefits"
      expect(json.first).not_to have_key("employee")
    end

    it "404 when missing" do
      get "/api/v1/benefits/0"
      expect(response).to have_http_status(:not_found)
      expect(json["error"]["message"]).to include("Couldn't find")
    end
  end

  describe "POST /api/v1/benefits" do
    let(:valid_params) { { benefit: { employee_id: 1, name: "Bonus", value: "150.00" } } }

    it "201 when everything is valid" do
      expect {
        post "/api/v1/benefits", params: valid_params
      }.to change(Benefit, :count).by(1)
      expect(response).to have_http_status(:created)
      expect(json["employee_id"]).to eq(1)
    end

    it "422 when fields are missing" do
      post "/api/v1/benefits", params: { benefit: { employee_id: 1 } }
      expect(response).to have_http_status(:unprocessable_content)
      expect(json["error"]["details"]).to include(match(/Name/), match(/Value/))
    end

    it "422 when the employee does not exist in employees-api" do
      post "/api/v1/benefits", params: { benefit: { employee_id: 999, name: "x", value: "1" } }
      expect(response).to have_http_status(:unprocessable_content)
      expect(json["error"]["message"]).to match(/Employee 999 not found/)
    end

    it "400 when the :benefit wrapper is missing" do
      post "/api/v1/benefits", params: { name: "x" }
      expect(response).to have_http_status(:bad_request)
    end
  end

  describe "PATCH /api/v1/benefits/:id" do
    let!(:benefit) { create(:benefit, employee_id: 1, name: "Before") }

    it "200 and updates" do
      patch "/api/v1/benefits/#{benefit.id}", params: { benefit: { name: "After" } }
      expect(response).to have_http_status(:ok)
      expect(benefit.reload.name).to eq("After")
    end

    it "422 when the new employee_id does not exist" do
      patch "/api/v1/benefits/#{benefit.id}", params: { benefit: { employee_id: 999 } }
      expect(response).to have_http_status(:unprocessable_content)
    end
  end

  describe "DELETE /api/v1/benefits/:id (soft)" do
    let!(:benefit) { create(:benefit) }

    it "204 and marks discarded without deleting the row" do
      expect {
        delete "/api/v1/benefits/#{benefit.id}"
      }.not_to change(Benefit, :count)
      expect(response).to have_http_status(:no_content)
      expect(benefit.reload).to be_discarded
    end
  end

  describe "POST /api/v1/benefits/:id/restore" do
    let!(:benefit) { create(:benefit).tap(&:discard) }

    it "200 and undoes the discard" do
      post "/api/v1/benefits/#{benefit.id}/restore"
      expect(response).to have_http_status(:ok)
      expect(benefit.reload).not_to be_discarded
      expect(json["discarded"]).to be false
    end
  end
end
