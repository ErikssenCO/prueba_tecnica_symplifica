module Api
  module V1
    class BenefitsController < ApplicationController
      before_action :set_benefit, only: %i[show update destroy restore]

      def index
        scope = params[:include_discarded] == "true" ? Benefit.all : Benefit.kept
        scope = scope.where(employee_id: params[:employee_id]) if params[:employee_id].present?

        render json: BenefitSerializer.render(scope.order(created_at: :desc))
      end

      def show
        render json: BenefitSerializer.render(@benefit, employee: Benefits::Enrich.call(@benefit))
      end

      def create
        benefit = Benefits::Create.call(benefit_params)
        render json: BenefitSerializer.render(benefit), status: :created
      end

      def update
        benefit = Benefits::Update.call(@benefit, benefit_params)
        render json: BenefitSerializer.render(benefit)
      end

      def destroy
        @benefit.discard
        head :no_content
      end

      def restore
        @benefit.undiscard
        render json: BenefitSerializer.render(@benefit)
      end

      private

      def set_benefit
        @benefit = Benefit.find(params[:id])
      end

      def benefit_params
        params.require(:benefit).permit(:employee_id, :name, :value)
      end
    end
  end
end
