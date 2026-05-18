require "rails_helper"

RSpec.describe Benefits::Create do
  let(:base) { ENV.fetch("EMPLOYEES_API_URL") }
  let(:employee) { { "id" => 1, "nombre" => "Ada", "cargo" => "Eng", "salario" => "5000000.00", "ciudad" => "Bogotá" } }
  let(:attributes) { { employee_id: 1, name: "Housing bonus", value: "200000.00" } }

  before do
    Rails.cache.clear
    stub_request(:get, "#{base}/api/employees").to_return(
      status: 200, body: [employee].to_json, headers: { "Content-Type" => "application/json" }
    )
  end

  it "creates the benefit when the employee exists" do
    expect { described_class.call(attributes) }.to change(Benefit, :count).by(1)
  end

  it "returns the persisted record" do
    benefit = described_class.call(attributes)
    expect(benefit).to be_persisted
    expect(benefit.employee_id).to eq(1)
  end

  it "raises EmployeesClient::NotFound when the employee does not exist" do
    expect {
      described_class.call(attributes.merge(employee_id: 999))
    }.to raise_error(EmployeesClient::NotFound)
  end

  it "does not create the benefit when the employee does not exist" do
    expect {
      begin
        described_class.call(attributes.merge(employee_id: 999))
      rescue EmployeesClient::NotFound
      end
    }.not_to change(Benefit, :count)
  end

  it "propagates ActiveRecord::RecordInvalid when fields are missing" do
    expect {
      described_class.call(employee_id: 1, name: nil, value: nil)
    }.to raise_error(ActiveRecord::RecordInvalid)
  end
end
