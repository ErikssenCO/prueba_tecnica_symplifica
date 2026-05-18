module Employees
  # Vista detalle para un employee externo: combina sus datos (employees-api)
  # con las coordenadas de su ciudad (Nominatim) y la lista de benefits
  # locales no eliminados que le pertenecen.
  #
  # Propaga EmployeesClient::NotFound al caller para que el controller lo
  # traduzca a 404 (el employee es el recurso principal de esta ruta).
  # Nominatim sigue siendo best-effort: si falla -> location: nil.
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
