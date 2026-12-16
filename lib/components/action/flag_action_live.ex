defmodule Bonfire.UI.Moderation.FlagActionLive do
  use Bonfire.UI.Common.Web, :stateless_component

  # a row of the Safety page, declared where the flag form reads it
  Bonfire.Common.Settings.declare_key([Bonfire.Social.Flags, :forward_by_default],
    category: :safety_flags,
    order: 1,
    name: l("Forward flags to remote instances by default"),
    description:
      l(
        "When flagging remote content, automatically check the 'Forward to remote instance' option."
      ),
    scopes: [:user, :instance],
    if: {Bonfire.UI.Me.SafetyFederationLive, :relevant?},
    type: :boolean,
    default: false
  )

  alias Bonfire.Social.Flags
  alias Bonfire.Common.Settings

  prop object, :any
  prop parent_id, :string, default: nil
  prop permalink, :string, default: nil
  prop label, :string, default: nil
  prop flagged, :any, default: nil
  prop hide_icon, :boolean, default: false
  prop object_type, :string, default: nil
  prop is_remote, :boolean, default: nil
end
