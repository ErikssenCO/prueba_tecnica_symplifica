module Benefits
  # Builds the enriched representation of the employee tied to a Benefit:
  # the employee data from employees-api plus the geocoded location of its
  # city from Nominatim.
  #
  # Best-effort by design:
  #   - employees-api unavailable  -> returns nil (caller embeds employee: null)
  #   - Nominatim unavailable      -> returns employee with location: nil
  #
  # The Benefit itself is never blocked: the enriched payload is additive.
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
