defmodule Bonfire.Social.Flags.LiveHandler do
  use Bonfire.UI.Common.Web, :live_handler

  # a guest is sent to the remote interaction flow by the handler itself
  @guest_allowed_events ~w(flag)

  # flag in LV
  def handle_event("flag", %{"object_id" => id} = params, socket) do
    # debug(socket)
    with {:ok, current_user} <- current_user_or_remote_interaction(socket, "flag", id),
         {:ok, _flag} <-
           Bonfire.Social.Flags.flag(
             current_user,
             id,
             comment: params["comment"],
             forward: params["forward"] == "true",
             forward_to_group: params["forward_to_group"] == "true"
           ) do
      Bonfire.UI.Common.OpenModalLive.close()

      {
        :noreply,
        socket
        |> assign_flash(:info, l("%{user_or_thing} flagged!", user_or_thing: params["type"]))
        |> assign(flagged: Map.get(assigns(socket), :flagged, []) ++ [{id, true}])
      }
    else
      {:error, _} ->
        {:noreply, assign_error(socket, l("Sorry, you cannot flag this"))}

      other ->
        other
    end
  end

  # unflag in LV
  def handle_event("unflag", %{"id" => id} = attrs, socket) do
    current_user = current_user_required!(socket)

    # whose report: who may remove it is for `Flags.unflag/3` to say, from where the post is, not from a `context` the client names
    subject =
      (attrs["subject"] &&
         Bonfire.Me.Users.by_id(attrs["subject"], current_user: current_user) |> from_ok()) ||
        current_user

    with {:ok, _} <-
           Bonfire.Social.Flags.unflag(subject, id,
             current_user: current_user,
             context: attrs["context"]
           )
           |> ok_unless_error() do
      {:noreply,
       socket
       |> assign_flash(:info, l("Unflagged!"))
       #  |> assign(flagged: Map.get(assigns(socket), :flagged, []) ++ [{id, false}])
       |> remove_activity()}
    end
  end

  def handle_event("unpublish", %{"id" => id, "context" => context} = attrs, socket) do
    current_user = current_user_required!(socket)

    subject =
      (attrs["subject"] &&
         Bonfire.Me.Users.by_id(attrs["subject"], current_user: current_user) |> from_ok()) ||
        current_user

    # the report first, while the post is still in the group, which is what lets its moderator dismiss it (`Flags.unflag/3`); then the removal, which checks the caller moderates the group: the button is only shown to moderators, but anyone can send this event
    with {:ok, _} <-
           Bonfire.Social.Flags.unflag(subject, id, current_user: current_user, context: context)
           |> ok_unless_error(),
         {:ok, _} <-
           maybe_apply(
             Bonfire.Classify.Categories,
             :remove_post_from_group,
             [current_user, context, id, [apply_now: Types.maybe_to_boolean(attrs["apply_now"])]],
             fallback_return: {:error, :not_found}
           ) do
      {:noreply,
       socket
       |> assign_flash(:info, l("Unpublished!"))
       #  |> assign(flagged: Map.get(assigns(socket), :flagged, []) ++ [{id, false}])
       |> remove_activity()}
    end
  end

  # the social UI extension is optional: without it the socket is left as is
  defp remove_activity(socket) do
    if activity_live = maybe_module(Bonfire.UI.Social.ActivityLive) do
      activity_live.remove(socket)
    else
      socket
    end
  end

  # what removing a report returns varies (deleted counts, `nil`), and only a refusal matters here, which the `with` turns into a flash
  defp ok_unless_error({:error, _} = refused), do: refused
  defp ok_unless_error(removed), do: {:ok, removed}
end
