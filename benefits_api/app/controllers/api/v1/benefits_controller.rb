module Api
  module V1
    class BenefitsController < ApplicationController
      before_action :set_benefit, only: %i[show update destroy restore]

      # GET /api/v1/benefits
      # Por defecto solo lista activos; ?include_discarded=true los incluye todos.
      # Filtro opcional ?employee_id=N
      def index
        scope = params[:include_discarded] == "true" ? Benefit.all : Benefit.kept
        scope = scope.where(employee_id: params[:employee_id]) if params[:employee_id].present?

        render json: BenefitSerializer.render(scope.order(created_at: :desc))
      end

      # GET /api/v1/benefits/:id
      # Vista detalle: enriquece con employee + location (Nominatim, XML).
      def show
        render json: BenefitSerializer.render(@benefit, employee: Benefits::Enrich.call(@benefit))
      end

      # POST /api/v1/benefits
      def create
        benefit = Benefits::Create.call(benefit_params)
        render json: BenefitSerializer.render(benefit), status: :created
      end

      # PATCH/PUT /api/v1/benefits/:id
      def update
        benefit = Benefits::Update.call(@benefit, benefit_params)
        render json: BenefitSerializer.render(benefit)
      end

      # DELETE /api/v1/benefits/:id  (soft delete)
      def destroy
        @benefit.discard
        head :no_content
      end

      # POST /api/v1/benefits/:id/restore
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
