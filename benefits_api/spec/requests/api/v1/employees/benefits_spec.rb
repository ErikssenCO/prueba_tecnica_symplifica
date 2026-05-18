require "rails_helper"

RSpec.describe "Api::V1::Employees::Benefits", type: :request do
  let(:employees_base) { ENV.fetch("EMPLOYEES_API_URL") }
  let(:nominatim_base) { ENV.fetch("NOMINATIM_BASE_URL") }
  let(:bogota_xml)     { Rails.root.join("spec/fixtures/nominatim/bogota.xml").read }
  let(:json)           { JSON.parse(response.body) }

  let(:employee_payload) do
    [{ "id" => 1, "nombre" => "Ana López", "cargo" => "Backend",
       "ciudad" => "Bogotá", "salario" => "3500.00" }]
  end

  before { Rails.cache.clear }

  context "GET /api/v1/employees/:employee_id/benefits" do
    context "happy path" do
      before do
        stub_request(:get, "#{employees_base}/api/employees")
          .to_return(status: 200, body: employee_payload.to_json,
                     headers: { "Content-Type" => "application/json" })

        stub_request(:get, "#{nominatim_base}/search")
          .with(query: hash_including(q: "Bogotá", format: "xml"))
          .to_return(status: 200, body: bogota_xml)

        create(:benefit, employee_id: 1, name: "Bono",    value: "200000")
        create(:benefit, employee_id: 1, name: "Auxilio", value: "150000")
      end

      it "200 con employee + location + benefits" do
        get "/api/v1/employees/1/benefits"

        expect(response).to have_http_status(:ok)
        expect(json["employee"]).to include("nombre" => "Ana López", "ciudad" => "Bogotá")
        expect(json["employee"]["location"]).to include("lat" => "4.6533326")
        expect(json["benefits"].size).to eq(2)
        expect(json["benefits"].map { |b| b["name"] }).to match_array(%w[Bono Auxilio])
      end
    end

    context "employee no existe en employees-api" do
      before do
        stub_request(:get, "#{employees_base}/api/employees")
          .to_return(status: 200, body: [].to_json,
                     headers: { "Content-Type" => "application/json" })
      end

      it "404" do
        get "/api/v1/employees/999/benefits"
        expect(response).to have_http_status(:not_found)
        expect(json["error"]["message"]).to match(/Employee 999 not found/)
      end
    end

    context "employees-api caído" do
      before do
        stub_request(:get, "#{employees_base}/api/employees").to_return(status: 500, body: "{}")
      end

      it "502" do
        get "/api/v1/employees/1/benefits"
        expect(response).to have_http_status(:bad_gateway)
      end
    end

    context "Nominatim caído pero employee OK" do
      before do
        stub_request(:get, "#{employees_base}/api/employees")
          .to_return(status: 200, body: employee_payload.to_json,
                     headers: { "Content-Type" => "application/json" })
        stub_request(:get, "#{nominatim_base}/search")
          .with(query: hash_including({})).to_return(status: 500, body: "")

        create(:benefit, employee_id: 1, name: "Bono")
      end

      it "200 con location: null (best-effort)" do
        get "/api/v1/employees/1/benefits"
        expect(response).to have_http_status(:ok)
        expect(json["employee"]["location"]).to be_nil
        expect(json["benefits"].size).to eq(1)
      end
    end

    context "employee existe pero no tiene benefits" do
      before do
        stub_request(:get, "#{employees_base}/api/employees")
          .to_return(status: 200, body: employee_payload.to_json,
                     headers: { "Content-Type" => "application/json" })
        stub_request(:get, "#{nominatim_base}/search")
          .with(query: hash_including({})).to_return(status: 200, body: bogota_xml)
      end

      it "200 con benefits: []" do
        get "/api/v1/employees/1/benefits"
        expect(response).to have_http_status(:ok)
        expect(json["benefits"]).to eq([])
      end
    end
  end
end
