Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  namespace :api do
    namespace :v1 do
      namespace :auth do
        post :login, to: "sessions#create"
      end

      resources :benefits do
        member do
          post :restore
        end
      end

      # Vista detalle por employee: GET /api/v1/employees/:employee_id/benefits
      resources :employees, only: [] do
        resources :benefits, only: [:index], module: :employees
      end
    end
  end
end
