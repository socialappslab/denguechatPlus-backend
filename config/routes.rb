# frozen_string_literal: true

require 'sidekiq/web'
require 'sidekiq-scheduler/web'

Sidekiq::Web.use Rack::Session::Cookie, secret: ENV.fetch('SIDEKIQ_WEBTOKEN')

Rails.application.routes.draw do
  get 'up' => 'rails/health#show', as: :rails_health_check
  get 'health' => 'health_checks#show', as: :health_check
  namespace :api do
    namespace :v1 do
      resources :users, only: %i[index update show] do
        get 'me', on: :collection, action: :show_current_user
        put 'change_team/', on: :collection, action: :change_team
        put 'change_house_block', on: :collection, action: :change_house_blocks
        put 'change_assignment', on: :collection, action: :change_assignment
        put 'change_avatar', on: :collection, action: :change_avatar
      end
      resources :roles, only: %i[index update create]
      resources :avatars, only: %i[index]
      resources :permissions, only: %i[index]
      namespace :users do
        resource :session, only: %i[create destroy], controller: :sessions do
          post 'refresh_token'
        end
        resource :accounts, only: %i[create], controller: :accounts
      end
      resources :recovery_password, only: [] do
        collection do
          post 'validate_phone', to: 'recovery_password#validate_phone'
          post 'validate_code', to: 'recovery_password#validate_code'
          post 'new_password', to: 'recovery_password#new_password'
        end
      end
      resources :organizations, only: %i[index]
      resources :special_places, only: %i[index]
      resources :houses, only: %i[index] do
        collection do
          get :list_to_visit
          get :orphan_houses
        end
      end
      resources :house_blocks, only: %i[index update] do
        get 'risk', to: 'house_blocks#risk', on: :member
      end
      resources :visits, only: %i[create index show update destroy] do
        collection do
          post :bulk_upload
          get :mine
        end
        resources :inspections, only: %i[index show create update]
        member do
          get :download_information
        end
      end
      resources :questionnaires, only: [] do
        collection do
          get :current
        end
      end
      resources :posts do
        member do
          post 'like'
        end
        resources :comments, only: %i[create destroy] do
          member do
            post 'like'
          end
        end
      end
      resources :points, only: [] do
        collection do
          get :accumulated_points
        end
      end
      resources :teams, only: %i[index create show update] do
        get 'stats', to: 'teams#stats', on: :member
      end
      resources :countries, only: [] do
        resources :states, only: [] do
          resources :cities, only: %i[index create show update]
        end
      end
      resources :neighborhoods, only: [] do
        get '/', to: 'neighborhoods#list_by_iquitos_location', on: :collection
      end
      resources :cities, only: [] do
        get '/', to: 'cities#list_by_country_and_state_assumption', on: :collection
      end
      resources :wedges, only: [] do
        get '/', to: 'public/wedges#index', on: :collection
        get 'stats', to: 'wedges#stats', on: :member
      end
      resources :reports, only: [] do
        get :house_status, on: :collection, action: :house_status
        get :brigadists_performance, on: :collection, action: :brigadists_performance
        get :tariki_houses, on: :collection, action: :tariki_houses
        get :tariki_ranking, on: :collection, action: :tariki_ranking
      end

      namespace :public do
        resources :organizations, only: %i[index], controller: '/api/v1/organizations'
        resources :cities, only: [] do
          get '/', to: '/api/v1/cities#list_by_country_and_state_assumption', on: :collection
        end
        resources :neighborhoods, only: [] do
          get '/', to: '/api/v1/neighborhoods#list_by_iquitos_location', on: :collection
        end
      end

      namespace :admin do
        resources :users, only: [] do
          member do
            put :change_status, controller: '/api/v1/users', action: 'change_status'
            delete :destroy, controller: '/api/v1/users', action: 'destroy'
          end
        end
      end

      get 'get_last_params', controller: 'get_last_params', action: 'index'
      get 'get_address', controller: 'get_address', action: 'find_address'
      post 'users/acknowledge_rewards', to: 'users#acknowledge_rewards'
      delete 'users/delete_account', to: 'users#delete_account'
    end
  end

  namespace :web do
    resources :change_images, only: [] do
      collection do
        get :question_images
        get :option_images
      end
      member do
        post :update_image
        post :update_image_question
      end
    end
    resources :sync_logs, only: %i[show index]
  end

  Sidekiq::Web.use Rack::Auth::Basic do |username, password|
    username_match = ActiveSupport::SecurityUtils.secure_compare(
      Digest::SHA256.hexdigest(username),
      Digest::SHA256.hexdigest(ENV.fetch('SIDEKIQ_USERNAME', ''))
    )

    password_match = ActiveSupport::SecurityUtils.secure_compare(
      Digest::SHA256.hexdigest(password),
      Digest::SHA256.hexdigest(ENV.fetch('SIDEKIQ_PASSWORD', ''))
    )

    username_match & password_match
  end

  mount Sidekiq::Web => '/sidekiq'

  # match '*unmatched', to: 'application#route_not_found', via: :all
end
