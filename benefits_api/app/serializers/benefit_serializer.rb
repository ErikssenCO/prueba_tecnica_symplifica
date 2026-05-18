class BenefitSerializer
  # Sentinel para diferenciar "no se pasó employee" (no embeber la key) de
  # "se pasó employee: nil" (embeber explícitamente como null).
  UNSET = Object.new.freeze
  private_constant :UNSET

  def self.render(record_or_collection, employee: UNSET)
    if record_or_collection.respond_to?(:map)
      record_or_collection.map { |b| new(b).as_json }
    else
      new(record_or_collection, employee: employee).as_json
    end
  end

  def initialize(benefit, employee: UNSET)
    @benefit  = benefit
    @employee = employee
  end

  def as_json
    payload = {
      id:           @benefit.id,
      employee_id:  @benefit.employee_id,
      name:         @benefit.name,
      value:        @benefit.value,
      discarded:    @benefit.discarded?,
      discarded_at: @benefit.discarded_at,
      created_at:   @benefit.created_at,
      updated_at:   @benefit.updated_at
    }
    payload[:employee] = @employee unless @employee.equal?(UNSET)
    payload
  end
end
