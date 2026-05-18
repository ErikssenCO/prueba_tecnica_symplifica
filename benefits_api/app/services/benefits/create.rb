module Benefits
  # Crea un Benefit garantizando que el employee_id exista en employees-api.
  # Lanza excepciones que el controller traduce a HTTP via rescue_from:
  #   - EmployeesClient::NotFound      -> 422
  #   - ActiveRecord::RecordInvalid    -> 422
  #   - EmployeesClient::Error         -> 502
  class Create
    def self.call(attributes)
      new(attributes).call
    end

    def initialize(attributes)
      @attributes = attributes
    end

    def call
      ensure_employee_exists!
      Benefit.create!(@attributes)
    end

    private

    def ensure_employee_exists!
      employee_id = @attributes[:employee_id] || @attributes["employee_id"]
      return if employee_id.blank?

      EmployeesClient.find(employee_id)
    end
  end
end
