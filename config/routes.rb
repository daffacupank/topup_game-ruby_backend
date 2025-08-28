Rails.application.routes.draw do
  scope :api do
    resources :orders, only: [:index, :show, :create]
    post 'midtrans/notify', to: 'orders#notify'
  end
end
