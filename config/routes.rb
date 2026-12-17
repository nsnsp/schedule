Rails.application.routes.draw do
  # static redirects
  get '/shadow-log/patroller', to: redirect('https://airtable.com/shriJDxEwrORVr9El')
  get '/shadow-log/candidate', to: redirect('https://airtable.com/shrRpyRyxydNcLuEf')

  # always use schedule (makes the Auto0 stuff work a little better)
  unless Rails.env.development?
    constraints subdomain: false do
      get ':any', to: redirect(subdomain: 'schedule', path: '/%{any}'), any: /.*/
    end
  end

  resources :commitments, only: [:index, :show, :create, :destroy] do
    collection do
      post 'notify_early'
      post 'notify_today'
    end
  end

  resources :identities, only: [:index, :show, :update, :destroy]
  resources :users do
    member do
      get 'commitments'
      get 'commitments_ics'
      put 'suspend'
      put 'unsuspend'
    end
  end

  # auth0
  get '/login', to: redirect('/')
  # A login starts with a POST to /auth/auth0, which OmniAuth handles before
  # it gets here. A GET comes from a browser reloading that page mid-login or
  # from an old link, so send it to the home page and its login button.
  get '/auth/auth0', to: redirect('/')
  post '/logout' => 'auth0#logout'
  get '/auth/auth0/callback' => 'auth0#callback'
  get '/auth/failure' => 'auth0#failure'

  # Touch icons in any size, such as /apple-touch-icon-240x240-precomposed.png.
  # The names that exist in public/ never get this far.
  get '/:name', to: 'touch_icons#show', format: false,
                name: /apple-touch-icon(-\d+x\d+)?(-precomposed)?\.png/

  # static
  # get '/*id' => 'pages#show', as: :page, format: false

  # root
  root 'pages#show', id: 'home'
end
