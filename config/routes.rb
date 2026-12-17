# frozen_string_literal: true

Spree::Core::Engine.add_routes do
  namespace :api, defaults: { format: 'json' } do
    namespace :v3 do
      namespace :store do
        resources :redirections, only: :index do
          get :resolve, on: :collection
        end
      end

      namespace :admin do
        resources :redirections, except: %i[new edit]
      end
    end
  end
end
