# frozen_string_literal: true

require 'sidekiq/web'

Rails.application.routes.draw do
  devise_for :users, skip: %i[registrations]

  mount LetterOpenerWeb::Engine, at: '/letter_opener' if Rails.env.development?

  authenticate :user, ->(user) { user.admin? } do
    mount Sidekiq::Web => '/sidekiq'
  end

  post 'internal/autoria/youtube_uploads', to: 'internal/autoria/youtube_uploads#create'

  namespace :youtube do
    post 'oauth/connect', to: 'oauth#connect', as: :oauth_connect
    get 'oauth/callback', to: 'oauth#callback', as: :oauth_callback
  end

  namespace :admin do
    root to: 'home#index'
    resources :youtube_connections, only: %i[index edit update] do
      member do
        patch :update_oauth
        delete :clear_oauth_app
        delete :disconnect
      end
    end
    resources :autoria_youtube_uploads, only: %i[index show]
    resource :settings, only: %i[show update] do
      post :sync_news_links
      delete :clear_google_oauth
      delete :clear_autoria_api_secret
      delete :clear_google_sheets
    end
    resources :sources, except: :show do
      post :fetch, on: :member
      post :test, on: :member
      post :toggle, on: :member
      post :parse, on: :member
      post :parse_all, on: :collection
      post :fetch_all, on: :collection
    end
    resources :posts, only: %i[index new create edit update destroy] do
      post :rewrite, on: :member
      post :publish, on: :member
      post :hide, on: :member
      post :regenerate, on: :member
    end
    resources :events, only: %i[index show] do
      post :publish, on: :member
      post :hide, on: :member
      post :regenerate, on: :member
      post :merge, on: :member
      post :split, on: :member
      post :ignore, on: :member
    end
  end

  get '(*path)', to: redirect { |_params, request|
    request.original_url.sub('www.', '')
  }, constraints: { host: /^www\./ }

  constraints locale: /en|ua|ru/ do
    get '/:locale', to: redirect('/', status: 301)
    get '/:locale/*path', to: redirect(status: 301) { |params, request|
      suffix = request.query_string.present? ? "?#{request.query_string}" : ''
      "/#{params[:path]}#{suffix}"
    }
  end

  root 'home#index'
  get 'about', to: 'pages#about', as: :about
  get 'contact', to: 'pages#contact', as: :contact
  get 'privacy', to: 'pages#privacy', as: :privacy
  get 'terms', to: 'pages#terms', as: :terms
  get 'feed', to: 'feeds#show', defaults: { format: :rss }, as: :feed
  get 'articles/:id', to: 'articles#show', as: :article
  get 'topics/:id', to: 'topics#show', as: :topic
  get ':section', to: 'categories#show', as: :section,
      constraints: { section: /world|politics|business|technology|science|culture|sport/ }

  match '*path', to: 'home#not_found', via: :all, constraints: lambda { |req|
    path = req.path
    path.exclude?('uploads') &&
      !path.start_with?('/rails/') &&
      !path.start_with?('/assets/') &&
      !path.start_with?('/internal/') &&
      !path.start_with?('/youtube/')
  }
end
