require "rails_helper"

RSpec.describe Benefits::Enrich do
  let(:employees_base)  { ENV.fetch("EMPLOYEES_API_URL") }
  let(:nominatim_base)  { ENV.fetch("NOMINATIM_BASE_URL") }
  let(:benefit)         { create(:benefit, employee_id: 1) }

  let(:employee_payload) do
    [{ "id" => 1, "nombre" => "Ana López", "cargo" => "Backend", "ciudad" => "Bogotá",
       "salario" => "3500.00", "createdAt" => "2026-01-01T00:00:00Z" }]
  end
  let(:bogota_xml) { Rails.root.join("spec/fixtures/nominatim/bogota.xml").read }

  before { Rails.cache.clear }

  context "happy path" do
    before do
      stub_request(:get, "#{employees_base}/api/employees")
        .to_return(status: 200, body: employee_payload.to_json,
                   headers: { "Content-Type" => "application/json" })

      stub_request(:get, "#{nominatim_base}/search")
        .with(query: hash_including(q: "Bogotá", format: "xml"))
        .to_return(status: 200, body: bogota_xml)
    end

    it "devuelve employee + location embedded" do
      result = described_class.call(benefit)

      expect(result).to include("id" => 1, "nombre" => "Ana López", "ciudad" => "Bogotá")
      expect(result["location"]).to include(lat: "4.6533326", lon: "-74.0836325")
    end

    it "expone solo los campos seguros del employee (no salario)" do
      result = described_class.call(benefit)
      expect(result.keys).to match_array(["id", "nombre", "cargo", "ciudad", "location"])
    end
  end

  context "cuando employees-api falla" do
    before do
      stub_request(:get, "#{employees_base}/api/employees").to_return(status: 500, body: "{}")
    end

    it "devuelve nil sin tumbar el flujo" do
      expect(described_class.call(benefit)).to be_nil
    end
  end

  context "cuando Nominatim falla" do
    before do
      stub_request(:get, "#{employees_base}/api/employees")
        .to_return(status: 200, body: employee_payload.to_json,
                   headers: { "Content-Type" => "application/json" })

      stub_request(:get, "#{nominatim_base}/search").with(query: hash_including({})).to_return(status: 500, body: "")
    end

    it "devuelve employee con location: nil" do
      result = described_class.call(benefit)
      expect(result).to include("nombre" => "Ana López")
      expect(result["location"]).to be_nil
    end
  end

  context "cuando el employee no existe en la lista remota" do
    before do
      stub_request(:get, "#{employees_base}/api/employees")
        .to_return(status: 200, body: [].to_json,
                   headers: { "Content-Type" => "application/json" })
    end

    it "devuelve nil" do
      expect(described_class.call(benefit)).to be_nil
    end
  end
end
