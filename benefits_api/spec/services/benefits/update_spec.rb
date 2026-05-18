require "rails_helper"

RSpec.describe Benefits::Update do
  let(:base) { ENV.fetch("EMPLOYEES_API_URL") }
  let(:benefit) { create(:benefit, employee_id: 1, name: "Bonus", value: "100.00") }

  before { Rails.cache.clear }

  context "when employee_id does not change" do
    it "updates without calling employees-api" do
      result = described_class.call(benefit, name: "Bonus updated")
      expect(result.reload.name).to eq("Bonus updated")
      expect(a_request(:get, "#{base}/api/employees")).not_to have_been_made
    end

    it "also does not call when the same employee_id is provided" do
      described_class.call(benefit, employee_id: 1, name: "x")
      expect(a_request(:get, "#{base}/api/employees")).not_to have_been_made
    end
  end

  context "when employee_id changes" do
    before do
      stub_request(:get, "#{base}/api/employees").to_return(
        status: 200,
        body: [{ "id" => 2, "nombre" => "Alan" }].to_json,
        headers: { "Content-Type" => "application/json" }
      )
    end

    it "validates the new employee_id against employees-api" do
      described_class.call(benefit, employee_id: 2)
      expect(benefit.reload.employee_id).to eq(2)
    end

    it "raises NotFound and does not persist when the new employee does not exist" do
      expect {
        described_class.call(benefit, employee_id: 999)
      }.to raise_error(EmployeesClient::NotFound)
      expect(benefit.reload.employee_id).to eq(1)
    end
  end
end
