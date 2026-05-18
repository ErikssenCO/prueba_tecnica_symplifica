class ApplicationController < ActionController::API
  include Authenticatable

  # Rails evalúa rescue_from de abajo hacia arriba: las clases más específicas
  # deben quedar al final para tener prioridad sobre sus padres.
  rescue_from ActiveRecord::RecordNotFound,        with: :render_not_found
  rescue_from ActiveRecord::RecordInvalid,         with: :render_unprocessable
  rescue_from ActionController::ParameterMissing,  with: :render_bad_request
  rescue_from EmployeesClient::Error,              with: :render_bad_gateway
  rescue_from EmployeesClient::ValidationError,    with: :render_unprocessable_remote_with_details
  rescue_from EmployeesClient::NotFound,           with: :render_unprocessable_remote

  private

  def render_error(status:, message:, details: [])
    render status: status, json: { error: { message: message, details: details } }
  end

  def render_not_found(exception)
    render_error(status: :not_found, message: exception.message)
  end

  def render_unprocessable(exception)
    render_error(
      status: :unprocessable_entity,
      message: "Validation failed",
      details: exception.record.errors.full_messages
    )
  end

  def render_bad_request(exception)
    render_error(status: :bad_request, message: exception.message)
  end

  def render_unprocessable_remote(exception)
    render_error(status: :unprocessable_entity, message: exception.message)
  end

  def render_unprocessable_remote_with_details(exception)
    render_error(
      status: :unprocessable_entity,
      message: exception.message,
      details: exception.field_errors
    )
  end

  def render_bad_gateway(exception)
    render_error(status: :bad_gateway, message: "Upstream service error: #{exception.message}")
  end
end
