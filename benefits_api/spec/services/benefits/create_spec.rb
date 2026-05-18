require "rails_helper"

RSpec.describe Benefits::Create do
  let(:base) { ENV.fetch("EMPLOYEES_API_URL") }
  let(:employee) { { "id" => 1, "nombre" => "Ada", "cargo" => "Eng", "salario" => "5000000.00", "ciudad" => "Bogotá" } }
  let(:attributes) { { employee_id: 1, name: "Bono vivienda", value: "200000.00" } }

  before do
    Rails.cache.clear
    stub_request(:get, "#{base}/api/employees").to_return(
      status: 200, body: [employee].to_json, headers: { "Content-Type" => "application/json" }
    )
  end

  it "crea el benefit cuando el employee existe" do
    expect { described_class.call(attributes) }.to change(Benefit, :count).by(1)
  end

  it "devuelve el record persistido" do
    benefit = described_class.call(attributes)
    expect(benefit).to be_persisted
    expect(benefit.employee_id).to eq(1)
  end

  it "lanza EmployeesClient::NotFound si el employee no existe" do
    expect {
      described_class.call(attributes.merge(employee_id: 999))
    }.to raise_error(EmployeesClient::NotFound)
  end

  it "no crea el benefit cuando el employee no existe" do
    expect {
      begin
        described_class.call(attributes.merge(employee_id: 999))
      rescue EmployeesClient::NotFound
      end
    }.not_to change(Benefit, :count)
  end

  it "propaga ActiveRecord::RecordInvalid cuando faltan campos" do
    expect {
      described_class.call(employee_id: 1, name: nil, value: nil)
    }.to raise_error(ActiveRecord::RecordInvalid)
  end
end
