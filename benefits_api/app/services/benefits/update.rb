module Benefits
  # Actualiza un Benefit. Si el employee_id cambia, valida que el nuevo exista
  # en employees-api antes de persistir.
  class Update
    def self.call(benefit, attributes)
      new(benefit, attributes).call
    end

    def initialize(benefit, attributes)
      @benefit = benefit
      @attributes = attributes
    end

    def call
      ensure_employee_exists! if employee_id_changing?
      @benefit.update!(@attributes)
      @benefit
    end

    private

    def employee_id_changing?
      new_id = @attributes[:employee_id] || @attributes["employee_id"]
      new_id.present? && new_id.to_i != @benefit.employee_id
    end

    def ensure_employee_exists!
      EmployeesClient.find(@attributes[:employee_id] || @attributes["employee_id"])
    end
  end
end
