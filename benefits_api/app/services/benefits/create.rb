module Benefits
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
