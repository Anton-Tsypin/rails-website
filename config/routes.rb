Rails.application.routes.draw do
  get "admin", to: "admin#edit"
  get "admin/login", to: "admin#login"
  post "admin/login", to: "admin#create"
  delete "admin/logout", to: "admin#logout"
  post "admin", to: "admin#update"
  get "admin/export", to: "admin#export"
  scope :admin do
    resources :paintings, except: :show do
      get :original, on: :member
      get :confirm, on: :member
      get :thumbnail, on: :member
    end
  end
  get "art/:id/:variant", to: "home#image", as: :art, constraints: { variant: /preview|thumbnail/ }
  post "works/:id/interest", to: "home#interest", as: :interest
  get "works/:id", to: "home#show", as: :artwork
  root "home#index"
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  # root "posts#index"
end
