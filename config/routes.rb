Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  root "dashboard#index"

  resources :imports, only: [:index, :new, :create] do
    member do
      post :retry
      get :download_errors
    end
  end

  resources :exports, only: [:index, :new, :create] do
    member do
      get :download
    end
  end

  resources :contacts, only: [:index, :destroy] do
    collection do
      delete :destroy_all
    end
  end
  
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  # root "posts#index"
end
