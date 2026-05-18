module Api
  module V1
    module Employees
      class BenefitsController < ApplicationController
        # El employee es el recurso principal aquí: si no existe -> 404.
        # Esto override el manejo global, que lo trata como 422 (caso enrich).
        rescue_from EmployeesClient::NotFound, with: :render_not_found_from_remote

        # GET /api/v1/employees/:employee_id/benefits
        def index
          render json: ::Employees::ShowWithBenefits.call(params[:employee_id])
        end

        private

        def render_not_found_from_remote(exception)
          render_error(status: :not_found, message: exception.message)
        end
      end
    end
  end
end
