Rails.application.routes.draw do
  root "questions#index"
  resources :questions, only: [:index, :create]

  get "up" => "rails/health#show", as: :rails_health_check
end
