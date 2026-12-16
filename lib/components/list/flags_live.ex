defmodule Bonfire.UI.Moderation.FlagsLive do
  use Bonfire.UI.Common.Web, :stateful_component

  Bonfire.Common.Settings.declare_settings_category(:privacy_flags,
    name: l("My flags"),
    parent: :privacy_safety,
    link: "/settings/user/flags",
    scopes: [:user],
    order: 2
  )

  Bonfire.Common.Settings.declare_settings_category(:privacy_instance_flags,
    name: l("Flagged by users"),
    parent: :privacy_safety,
    link: "/settings/instance/flags",
    scopes: [:instance],
    order: 2,
    access: [edit: :mediate]
  )

  declare_extension(l("UI for moderation"),
    icon: "bxs:flag-alt",
    emoji: "🚩",
    description:
      l("User interfaces for flagging content or users, and reviewing and acting on them.")
  )

  Settings.declare_instance_tab(:flags, access: [edit: :mediate])

  #
  prop feed_count, :string, default: nil
  prop scope, :any, default: nil

  def update(assigns, socket) do
    {:ok,
     socket
     |> assign(assigns)
     |> assign(feed_id: :flags)}
  end

  # def handle_params(%{"tab" => tab} = _params, _url, socket) do
  #   {:noreply,
  #    assign(socket,
  #      selected_tab: tab
  #    )}
  # end

  # def handle_params(%{} = _params, _url, socket) do
  #   {:noreply,
  #    assign(socket,
  #      current_user: Fake.user_live()
  #    )}
  # end
end
