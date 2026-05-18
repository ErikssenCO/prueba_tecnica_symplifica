require "rails_helper"

RSpec.describe EmployeesClient do
  let(:base) { ENV.fetch("EMPLOYEES_API_URL") }
  let(:employees) do
    [
      { "id" => 1, "nombre" => "Ada Lovelace",  "cargo" => "Engineer", "salario" => "5000000.00", "ciudad" => "Bogotá" },
      { "id" => 2, "nombre" => "Alan Turing",   "cargo" => "Engineer", "salario" => "6000000.00", "ciudad" => "Medellín" }
    ]
  end

  before { Rails.cache.clear }

  describe ".list" do
    it "obtiene la lista desde GET /api/employees" do
      stub = stub_request(:get, "#{base}/api/employees")
              .to_return(status: 200, body: employees.to_json, headers: { "Content-Type" => "application/json" })

      expect(described_class.list).to eq(employees)
      expect(stub).to have_been_requested
    end

    it "cachea la respuesta entre llamadas consecutivas" do
      stub = stub_request(:get, "#{base}/api/employees")
              .to_return(status: 200, body: employees.to_json, headers: { "Content-Type" => "application/json" })

      3.times { described_class.list }

      expect(stub).to have_been_requested.once
    end

    it "force_refresh ignora el cache" do
      stub = stub_request(:get, "#{base}/api/employees")
              .to_return(status: 200, body: employees.to_json, headers: { "Content-Type" => "application/json" })

      described_class.list
      described_class.list(force_refresh: true)

      expect(stub).to have_been_requested.twice
    end

    it "lanza Error cuando el upstream falla con 500" do
      stub_request(:get, "#{base}/api/employees")
        .to_return(status: 500, body: { message: "boom" }.to_json, headers: { "Content-Type" => "application/json" })

      expect { described_class.list }.to raise_error(EmployeesClient::Error, /500/)
    end
  end

  describe ".find" do
    before do
      stub_request(:get, "#{base}/api/employees")
        .to_return(status: 200, body: employees.to_json, headers: { "Content-Type" => "application/json" })
    end

    it "devuelve el employee cuyo id coincide" do
      expect(described_class.find(2)["nombre"]).to eq("Alan Turing")
    end

    it "acepta strings como id" do
      expect(described_class.find("1")["nombre"]).to eq("Ada Lovelace")
    end

    it "lanza NotFound si no existe" do
      expect { described_class.find(999) }.to raise_error(EmployeesClient::NotFound)
    end
  end

  describe ".exists?" do
    before do
      stub_request(:get, "#{base}/api/employees")
        .to_return(status: 200, body: employees.to_json, headers: { "Content-Type" => "application/json" })
    end

    it { expect(described_class.exists?(1)).to be true }
    it { expect(described_class.exists?(999)).to be false }
  end

  describe ".create" do
    let(:attrs) { { nombre: "Grace Hopper", cargo: "Engineer", salario: "7000000.00", ciudad: "Cali" } }
    let(:created) { attrs.merge(id: 3).transform_keys(&:to_s) }

    it "envía POST /api/employees y devuelve el body parseado" do
      stub = stub_request(:post, "#{base}/api/employees")
              .with(body: attrs.to_json, headers: { "Content-Type" => "application/json" })
              .to_return(status: 201, body: created.to_json, headers: { "Content-Type" => "application/json" })

      expect(described_class.create(attrs)).to eq(created)
      expect(stub).to have_been_requested
    end

    it "lanza ValidationError con field_errors cuando upstream responde 400" do
      body = { message: "Validation failed", fieldErrors: [{ "field" => "nombre", "error" => "no puede estar vacío" }] }
      stub_request(:post, "#{base}/api/employees")
        .to_return(status: 400, body: body.to_json, headers: { "Content-Type" => "application/json" })

      expect { described_class.create(attrs) }.to raise_error(EmployeesClient::ValidationError) do |e|
        expect(e.message).to eq("Validation failed")
        expect(e.field_errors.first["field"]).to eq("nombre")
      end
    end
  end
end
