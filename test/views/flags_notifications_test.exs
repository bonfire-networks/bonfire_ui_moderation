defmodule Bonfire.UI.Moderation.Notifications.Flag.Test do
  use Bonfire.UI.Moderation.ConnCase, async: System.get_env("TEST_UI_ASYNC") != "no"

  alias Bonfire.Me.Users
  alias Bonfire.Social.Fake
  alias Bonfire.Social.Flags
  alias Bonfire.Posts

  describe "show" do
    test "flags on a user (which admin has permission to see) in admin's notifications" do
      some_account = fake_account!()
      {:ok, someone} = Users.make_admin(fake_user!(some_account), skip_boundary_check: true)
      poster = fake_user!()

      # Create a post
      attrs = %{post_content: %{html_body: "epic html post"}}

      assert {:ok, post} =
               Posts.publish(current_user: poster, post_attrs: attrs, boundary: "public")

      # Flag the post
      flagger = fake_user!()
      Flags.flag(flagger, poster)

      # Check notifications
      conn(user: someone, account: some_account)
      |> visit("/notifications")
      |> assert_has_or_open_browser("[data-id=feed] article", text: poster.profile.name)
      |> assert_has("[data-role=notification_subject][data-verb=flag] [data-id=subject_name]",
        text: flagger.profile.name
      )
      |> refute_has("[data-role=notification_subject][data-verb=flag] [data-id=subject_name]",
        text: poster.profile.name
      )
    end

    test "flags on a post (which admin has permission to see) in admin's notifications" do
      some_account = fake_account!()
      {:ok, someone} = Users.make_admin(fake_user!(some_account), skip_boundary_check: true)
      poster = fake_user!()

      # Create a post
      attrs = %{post_content: %{html_body: "epic html post"}}

      assert {:ok, post} =
               Posts.publish(current_user: poster, post_attrs: attrs, boundary: "public")

      # Flag the post
      flagger = fake_user!()
      Flags.flag(flagger, post)

      # Check notifications
      conn(user: someone, account: some_account)
      |> visit("/notifications")
      |> assert_has_or_open_browser("[data-id=feed] article", text: "epic html post")
      |> assert_has("[data-id=feed] article", text: flagger.profile.name)
      |> assert_has("[data-id=feed] article", text: "flagged")
      |> assert_has("[data-role=notification_subject][data-verb=flag] [data-id=subject_name]",
        text: flagger.profile.name
      )
      |> refute_has("[data-role=notification_subject][data-verb=flag] [data-id=subject_name]",
        text: poster.profile.name
      )
    end

    test "flags on a post (which admin has permission to see) in admin's notifications has subject of the object flagged preloaded" do
      some_account = fake_account!()
      {:ok, someone} = Users.make_admin(fake_user!(some_account), skip_boundary_check: true)
      poster = fake_user!()

      # Create a post
      attrs = %{post_content: %{html_body: "epic html post"}}

      assert {:ok, post} =
               Posts.publish(current_user: poster, post_attrs: attrs, boundary: "public")

      # Flag the post
      flagger = fake_user!()
      Flags.flag(flagger, post)

      # Check notifications
      conn(user: someone, account: some_account)
      |> visit("/notifications")
      |> assert_has_or_open_browser("[data-id=feed] article", text: poster.profile.name)
      |> assert_has("[data-id=feed] article", text: "flagged")
    end

    test "flags on a post (which admin does not explicitly have permission to see) in admin's notifications" do
      alice_account = fake_account!()
      alice = fake_admin!(alice_account)
      bob = fake_user!()

      # only someone who can read a post may flag it, so the flagger is mentioned (and may read it) while the admin is not
      flagger = fake_user!()

      # Create a post with limited visibility
      attrs = %{post_content: %{html_body: "@#{flagger.character.username} epic html post"}}

      assert {:ok, post} =
               Posts.publish(current_user: bob, post_attrs: attrs, boundary: "mentions")

      # Flag the post
      {:ok, post} = Flags.flag(flagger, post)

      # Check notifications
      conn(user: alice, account: alice_account)
      |> visit("/notifications")
      # |> PhoenixTest.open_browser()
      |> assert_has_or_open_browser("[data-id=feed] article", text: "epic html post")
      |> assert_has("[data-id=feed] article", text: flagger.profile.name)
      |> assert_has("[data-id=feed] article", text: "flagged")
      |> assert_has("[data-role=notification_subject][data-verb=flag] [data-id=subject_name]",
        text: flagger.profile.name
      )
      |> refute_has("[data-role=notification_subject][data-verb=flag] [data-id=subject_name]",
        text: bob.profile.name
      )
    end

    test "flags on a post (which admin does not explicitly have permission to see) in the instance's flags list" do
      alice_account = fake_account!()
      alice = fake_admin!(alice_account)
      bob = fake_user!()

      # only someone who can read a post may flag it, so the flagger is mentioned (and may read it) while the admin is not
      flagger = fake_user!()

      assert {:ok, post} =
               Posts.publish(
                 current_user: bob,
                 post_attrs: %{
                   post_content: %{html_body: "@#{flagger.character.username} epic html post"}
                 },
                 boundary: "mentions"
               )

      {:ok, _} = Flags.flag(flagger, post)

      conn(user: alice, account: alice_account)
      |> visit("/settings/instance/flags")
      |> wait_async()
      |> within("#flags_list", fn session ->
        session
        |> assert_has_or_open_browser("article", text: "epic html post")
        |> refute_has("[data-role=restricted_content]")
      end)
    end

    test "non-admin user does not receive flag notifications" do
      # Create non-admin user
      carl_account = fake_account!()
      carl = fake_user!(carl_account)

      poster = fake_user!()

      # Create a post
      attrs = %{post_content: %{html_body: "some flagged post"}}

      assert {:ok, post} =
               Posts.publish(current_user: poster, post_attrs: attrs, boundary: "public")

      # Another user flags the post
      flagger = fake_user!()
      Flags.flag(flagger, post)

      # Non-admin carl should not see flag notifications
      conn(user: carl, account: carl_account)
      |> visit("/notifications")
      |> refute_has("[data-id=feed] article", text: "flagged")
    end
  end
end
