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
      create(:benefit, employee_id: 1, name: "Activo")
      create(:benefit, employee_id: 1, name: "Eliminado").discard
    end

    it "por defecto devuelve solo los kept" do
      get "/api/v1/benefits"
      expect(response).to have_http_status(:ok)
      expect(json.size).to eq(1)
      expect(json.first["name"]).to eq("Activo")
    end

    it "include_discarded=true devuelve todos" do
      get "/api/v1/benefits", params: { include_discarded: "true" }
      expect(json.size).to eq(2)
    end

    it "filtra por employee_id" do
      create(:benefit, employee_id: 99, name: "Otro")
      get "/api/v1/benefits", params: { employee_id: 99 }
      expect(json.map { |b| b["name"] }).to eq(["Otro"])
    end
  end

  describe "GET /api/v1/benefits/:id" do
    let(:benefit)        { create(:benefit, employee_id: 1) }
    let(:nominatim_base) { ENV.fetch("NOMINATIM_BASE_URL") }
    let(:bogota_xml)     { Rails.root.join("spec/fixtures/nominatim/bogota.xml").read }

    it "200 con el recurso y employee enriquecido (Nominatim XML)" do
      stub_request(:get, "#{nominatim_base}/search")
        .with(query: hash_including(q: "Bogotá", format: "xml"))
        .to_return(status: 200, body: bogota_xml)

      get "/api/v1/benefits/#{benefit.id}"

      expect(response).to have_http_status(:ok)
      expect(json["id"]).to eq(benefit.id)
      expect(json["employee"]).to include("nombre" => "Ada", "ciudad" => "Bogotá")
      expect(json["employee"]["location"]).to include("lat" => "4.6533326", "lon" => "-74.0836325")
    end

    it "embebe employee con location: null si Nominatim falla" do
      stub_request(:get, "#{nominatim_base}/search").with(query: hash_including({})).to_return(status: 500, body: "")
      get "/api/v1/benefits/#{benefit.id}"
      expect(response).to have_http_status(:ok)
      expect(json["employee"]["location"]).to be_nil
    end

    it "embebe employee: null si employees-api falla" do
      stub_request(:get, "#{base}/api/employees").to_return(status: 500, body: "{}")
      get "/api/v1/benefits/#{benefit.id}"
      expect(response).to have_http_status(:ok)
      expect(json).to have_key("employee")
      expect(json["employee"]).to be_nil
    end

    it "index NO trae employee (solo show enriquece)" do
      benefit  # crea el record
      get "/api/v1/benefits"
      expect(json.first).not_to have_key("employee")
    end

    it "404 si no existe" do
      get "/api/v1/benefits/0"
      expect(response).to have_http_status(:not_found)
      expect(json["error"]["message"]).to include("Couldn't find")
    end
  end

  describe "POST /api/v1/benefits" do
    let(:valid_params) { { benefit: { employee_id: 1, name: "Bono", value: "150.00" } } }

    it "201 cuando todo es válido" do
      expect {
        post "/api/v1/benefits", params: valid_params
      }.to change(Benefit, :count).by(1)
      expect(response).to have_http_status(:created)
      expect(json["employee_id"]).to eq(1)
    end

    it "422 cuando faltan campos" do
      post "/api/v1/benefits", params: { benefit: { employee_id: 1 } }
      expect(response).to have_http_status(:unprocessable_content)
      expect(json["error"]["details"]).to include(match(/Name/), match(/Value/))
    end

    it "422 cuando el employee no existe en employees-api" do
      post "/api/v1/benefits", params: { benefit: { employee_id: 999, name: "x", value: "1" } }
      expect(response).to have_http_status(:unprocessable_content)
      expect(json["error"]["message"]).to match(/Employee 999 not found/)
    end

    it "400 cuando el wrapper :benefit falta" do
      post "/api/v1/benefits", params: { name: "x" }
      expect(response).to have_http_status(:bad_request)
    end
  end

  describe "PATCH /api/v1/benefits/:id" do
    let!(:benefit) { create(:benefit, employee_id: 1, name: "Antes") }

    it "200 y actualiza" do
      patch "/api/v1/benefits/#{benefit.id}", params: { benefit: { name: "Después" } }
      expect(response).to have_http_status(:ok)
      expect(benefit.reload.name).to eq("Después")
    end

    it "422 si el nuevo employee_id no existe" do
      patch "/api/v1/benefits/#{benefit.id}", params: { benefit: { employee_id: 999 } }
      expect(response).to have_http_status(:unprocessable_content)
    end
  end

  describe "DELETE /api/v1/benefits/:id (soft)" do
    let!(:benefit) { create(:benefit) }

    it "204 y marca discarded sin borrar fila" do
      expect {
        delete "/api/v1/benefits/#{benefit.id}"
      }.not_to change(Benefit, :count)
      expect(response).to have_http_status(:no_content)
      expect(benefit.reload).to be_discarded
    end
  end

  describe "POST /api/v1/benefits/:id/restore" do
    let!(:benefit) { create(:benefit).tap(&:discard) }

    it "200 y deshace el discard" do
      post "/api/v1/benefits/#{benefit.id}/restore"
      expect(response).to have_http_status(:ok)
      expect(benefit.reload).not_to be_discarded
      expect(json["discarded"]).to be false
    end
  end
end
