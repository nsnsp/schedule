require_relative "boot"

require "rails/all"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module Nsnsp
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.1

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[assets tasks])

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # config.time_zone = "Central Time (US & Canada)"
    # config.eager_load_paths << Rails.root.join("extras")
    config.time_zone = 'Pacific Time (US & Canada)'

    # PaperTrail keeps each change as YAML in versions.object_changes and, since
    # version 13, reads it back with YAML.safe_load, which refuses any class
    # that isn't listed here. When it refuses, PaperTrail gives back an empty
    # set of changes rather than raising, so the "Changes" tables lose their
    # old and new values without any error.
    #
    # Time and Date are in nearly every row (updated_at, a commitment's date).
    # The rest are what the PaperTrail and Rails versions of earlier years
    # wrote into rows that are still in the table.
    config.active_record.yaml_column_permitted_classes = [
      Symbol, Date, Time,
      ActiveSupport::TimeWithZone, ActiveSupport::TimeZone,
      ActiveSupport::HashWithIndifferentAccess
    ]

    # Active Storage isn't used, so don't look for an image variant processor
    # (avoids a warning about the missing image_processing gem).
    config.active_storage.variant_processor = :disabled

    # Action Cable isn't used (there are no channels), so don't mount its
    # WebSocket endpoint at /cable.
    config.action_cable.mount_path = nil
  end
end
