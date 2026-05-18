require "rails_helper"

RSpec.describe Benefits::Update do
  let(:base) { ENV.fetch("EMPLOYEES_API_URL") }
  let(:benefit) { create(:benefit, employee_id: 1, name: "Bono", value: "100.00") }

  before { Rails.cache.clear }

  context "cuando employee_id no cambia" do
    it "actualiza sin llamar a employees-api" do
      result = described_class.call(benefit, name: "Bono actualizado")
      expect(result.reload.name).to eq("Bono actualizado")
      expect(a_request(:get, "#{base}/api/employees")).not_to have_been_made
    end

    it "tampoco llama cuando se pasa el mismo employee_id" do
      described_class.call(benefit, employee_id: 1, name: "x")
      expect(a_request(:get, "#{base}/api/employees")).not_to have_been_made
    end
  end

  context "cuando employee_id cambia" do
    before do
      stub_request(:get, "#{base}/api/employees").to_return(
        status: 200,
        body: [{ "id" => 2, "nombre" => "Alan" }].to_json,
        headers: { "Content-Type" => "application/json" }
      )
    end

    it "valida el nuevo employee_id contra employees-api" do
      described_class.call(benefit, employee_id: 2)
      expect(benefit.reload.employee_id).to eq(2)
    end

    it "lanza NotFound y no persiste si el nuevo employee no existe" do
      expect {
        described_class.call(benefit, employee_id: 999)
      }.to raise_error(EmployeesClient::NotFound)
      expect(benefit.reload.employee_id).to eq(1)
    end
  end
end
