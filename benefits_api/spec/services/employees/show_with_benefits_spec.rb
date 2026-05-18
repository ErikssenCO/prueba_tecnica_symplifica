require "rails_helper"

RSpec.describe Employees::ShowWithBenefits do
  let(:employees_base) { ENV.fetch("EMPLOYEES_API_URL") }
  let(:nominatim_base) { ENV.fetch("NOMINATIM_BASE_URL") }
  let(:bogota_xml)     { Rails.root.join("spec/fixtures/nominatim/bogota.xml").read }

  let(:employee_payload) do
    [{ "id" => 1, "nombre" => "Ana López", "cargo" => "Backend",
       "ciudad" => "Bogotá", "salario" => "3500.00" }]
  end

  before do
    Rails.cache.clear
    stub_request(:get, "#{employees_base}/api/employees")
      .to_return(status: 200, body: employee_payload.to_json,
                 headers: { "Content-Type" => "application/json" })
  end

  context "happy path" do
    before do
      stub_request(:get, "#{nominatim_base}/search")
        .with(query: hash_including(q: "Bogotá", format: "xml"))
        .to_return(status: 200, body: bogota_xml)

      create(:benefit, employee_id: 1, name: "Bono",     value: "200000")
      create(:benefit, employee_id: 1, name: "Auxilio",  value: "150000")
      create(:benefit, employee_id: 99, name: "De otro", value: "1")
      create(:benefit, employee_id: 1, name: "Borrado",  value: "1").discard
    end

    it "devuelve employee + location + benefits del employee_id" do
      result = described_class.call(1)

      expect(result[:employee]).to include("id" => 1, "nombre" => "Ana López", "ciudad" => "Bogotá")
      expect(result[:employee]["location"]).to include(lat: "4.6533326")
      expect(result[:benefits].map { |b| b[:name] }).to match_array(%w[Bono Auxilio])
    end

    it "ordena benefits por created_at descendente" do
      result = described_class.call(1)
      names = result[:benefits].map { |b| b[:name] }
      expect(names).to eq(%w[Auxilio Bono])
    end

    it "excluye benefits discarded" do
      result = described_class.call(1)
      expect(result[:benefits].map { |b| b[:name] }).not_to include("Borrado")
    end

    it "excluye benefits de otros employees" do
      result = described_class.call(1)
      expect(result[:benefits].map { |b| b[:name] }).not_to include("De otro")
    end
  end

  context "employee sin benefits" do
    before do
      stub_request(:get, "#{nominatim_base}/search")
        .with(query: hash_including({})).to_return(status: 200, body: bogota_xml)
    end

    it "devuelve employee y benefits: []" do
      result = described_class.call(1)
      expect(result[:employee]).to be_present
      expect(result[:benefits]).to eq([])
    end
  end

  context "Nominatim falla" do
    before do
      stub_request(:get, "#{nominatim_base}/search")
        .with(query: hash_including({})).to_return(status: 500, body: "")
    end

    it "devuelve employee con location: nil (best-effort)" do
      result = described_class.call(1)
      expect(result[:employee]["location"]).to be_nil
      expect(result[:employee]["nombre"]).to eq("Ana López")
    end
  end

  context "employee no existe en employees-api" do
    it "propaga EmployeesClient::NotFound" do
      expect { described_class.call(999) }.to raise_error(EmployeesClient::NotFound)
    end
  end
end
