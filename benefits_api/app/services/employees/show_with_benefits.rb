module Employees
  class ShowWithBenefits
    def self.call(employee_id)
      new(employee_id).call
    end

    def initialize(employee_id)
      @employee_id = employee_id
    end

    def call
      employee = EmployeesClient.find(@employee_id)

      {
        employee: build_employee_payload(employee),
        benefits: BenefitSerializer.render(scoped_benefits)
      }
    end

    private

    def build_employee_payload(employee)
      employee.slice("id", "nombre", "cargo", "ciudad").merge(
        "location" => NominatimClient.geocode(employee["ciudad"])
      )
    end

    def scoped_benefits
      Benefit.kept.where(employee_id: @employee_id).order(created_at: :desc)
    end
  end
end
