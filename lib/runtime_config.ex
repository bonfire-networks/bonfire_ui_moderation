defmodule Bonfire.UI.Moderation.RuntimeConfig do
  use Bonfire.Common.Localise

  @behaviour Bonfire.Common.ConfigModule
  def config_module, do: true

  @doc """
  NOTE: you can override this default config in your app's `runtime.exs`, by placing similarly-named config keys below the `Bonfire.Common.Config.LoadExtensionsConfig.load_configs()` line
  """
  def config do
    import Config

    # Who may open each of this extension's instance settings tabs (`Bonfire.UI.Me.InstanceSettings`): `edit:` may change it, `read:` may only look. Keyword lists, so another extension or a flavour can override one field without restating the tab.
    config :bonfire_ui_me, Bonfire.UI.Me.InstanceSettings,
      tabs: [flags: [access: [edit: :mediate]]]

    # config :bonfire_ui_social,
    #   modularity: :disabled

    # config :bonfire, :ui,
    #   profile: [
    #     sections: [
    #     ],
    #     navigation: [
    #     ],
    #     widgets: []
    #   ]
  end
end
