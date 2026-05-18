module Benefits
  class Enrich
    def self.call(benefit)
      new(benefit).call
    end

    def initialize(benefit)
      @benefit = benefit
    end

    def call
      employee = fetch_employee
      return nil unless employee

      employee.slice("id", "nombre", "cargo", "ciudad").merge(
        "location" => NominatimClient.geocode(employee["ciudad"])
      )
    end

    private

    def fetch_employee
      EmployeesClient.find(@benefit.employee_id)
    rescue EmployeesClient::Error
      nil
    end
  end
end
