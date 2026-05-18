module Api
  module V1
    module Employees
      class BenefitsController < ApplicationController
        rescue_from EmployeesClient::NotFound, with: :render_not_found_from_remote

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
