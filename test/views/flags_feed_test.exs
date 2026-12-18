defmodule Bonfire.UI.Moderation.FlagsFeedTest do
  use Bonfire.UI.Moderation.ConnCase, async: System.get_env("TEST_UI_ASYNC") != "no"

  alias Bonfire.Social.Fake
  alias Bonfire.Posts
  alias Bonfire.Social.Graph.Follows
  alias Bonfire.Me.Accounts
  alias Bonfire.Me.Users
  alias Bonfire.Files.Test
  import Bonfire.Common.Enums

  setup do
    admin_account = fake_account!()
    admin = fake_admin!(admin_account)
    account = fake_account!()
    me = fake_user!(account)
    alice = fake_user!(account)
    bob = fake_user!(account)
    carl = fake_user!(account)

    conn = conn(user: me, account: account)

    {:ok,
     admin: admin,
     conn: conn,
     account: account,
     me: me,
     alice: alice,
     bob: bob,
     carl: carl,
     admin_account: admin_account}
  end

  test "My flags should not appear on local feed, and only on flagged feed or flags list", %{
    conn: conn,
    me: me,
    account: account,
    alice: alice,
    admin: admin,
    admin_account: admin_account
  } do
    # admin = fake_admin!(account)

    refute Accounts.is_admin?(account)
    assert Accounts.is_admin?(admin)

    # Alice creates a post
    content = "here is an epic html post"
    attrs = %{post_content: %{html_body: content}}
    assert {:ok, post} = Posts.publish(current_user: alice, post_attrs: attrs, boundary: "local")

    {:ok, _flag} = Bonfire.Social.Flags.flag(me, post.id)

    # Check views as myself (non-admin)
    conn
    |> visit("/feed/local")
    |> refute_has("div[data-role=flagged_by]")

    # Check my flags view as myself
    conn
    |> visit("/settings/user/flags")
    |> assert_has("div[data-role=flagged_by]")

    # Check views as Alice (non-admin & author of flagged post)
    conn(user: alice, account: account)
    |> visit("/feed/local")
    |> refute_has("div[data-role=flagged_by]")

    conn(user: alice, account: account)
    |> visit("/settings/user/flags")
    |> refute_has("div[data-role=flagged_by]")

    # Check views as admin
    conn(user: admin, account: account)
    |> visit("/feed/local")
    |> refute_has("div[data-role=flagged_by]")

    # Check admin flags view
    conn(user: admin, account: admin_account)
    |> visit("/settings/instance/flags")
    |> assert_has("div[data-role=flagged_by]")
  end

  test "Flags from other users should not appear", %{
    conn: conn,
    me: me,
    account: account,
    alice: alice,
    bob: bob
  } do
    # Alice creates a post
    content = "here is an epic html post"
    attrs = %{post_content: %{html_body: content}}
    assert {:ok, post} = Posts.publish(current_user: alice, post_attrs: attrs, boundary: "local")

    {:ok, _flag} = Bonfire.Social.Flags.flag(me, post.id)

    # Check as myself
    conn
    |> visit("/feed/local")
    |> refute_has("div[data-role=flagged_by]")

    conn
    |> visit("/settings/user/flags")
    |> assert_has("div[data-role=flagged_by]")

    # Check as Alice
    conn(user: alice, account: account)
    |> visit("/feed/local")
    |> refute_has("div[data-role=flagged_by]")

    conn(user: alice, account: account)
    |> visit("/settings/user/flags")
    |> refute_has("div[data-role=flagged_by]")

    # Check as Bob
    conn(user: bob, account: account)
    |> visit("/feed/local")
    |> refute_has("div[data-role=flagged_by]")

    conn(user: bob, account: account)
    |> visit("/settings/user/flags")
    |> refute_has("div[data-role=flagged_by]")
  end

  test "When I flag an activity, I want to see the flag in my flags feed in settings", %{
    conn: conn,
    me: me,
    account: account,
    alice: alice
  } do
    # Alice creates a post
    content = "here is an epic html post"
    attrs = %{post_content: %{html_body: content}}
    assert {:ok, post} = Posts.publish(current_user: alice, post_attrs: attrs, boundary: "local")

    # Flag the post
    {:ok, flag} = Bonfire.Social.Flags.flag(me, post.id)

    # Check my flags feed
    conn
    |> visit("/settings/user/flags")
    |> assert_has("article", text: content)
  end

  test "As an admin, When a user flags an activity with a comment, I want to see the activity and comment in flags feed in admin settings",
       %{conn: conn, me: me, account: account, alice: alice, bob: bob} do
    # Make myself an admin
    {:ok, me} = Bonfire.Me.Users.make_admin(me, skip_boundary_check: true)

    # Alice creates a post
    content = "here is an epic html post"
    attrs = %{post_content: %{html_body: content}}
    assert {:ok, post} = Posts.publish(current_user: alice, post_attrs: attrs, boundary: "local")

    # Bob flags the post
    {:ok, flag} = Bonfire.Social.Flags.flag(bob, post.id, comment: "comment on flag")

    # Check admin flags view
    conn(user: me, account: account)
    |> visit("/settings/instance/flags")
    |> assert_has("article", text: content)
    |> assert_has("article", text: "comment on flag")
  end

  test "As an admin, When a user flags another user I want to see the user flagged in flags feed in admin settings",
       %{conn: conn, me: me, account: account, alice: alice, bob: bob} do
    # Make myself an admin
    {:ok, me} = Bonfire.Me.Users.make_admin(me, skip_boundary_check: true)

    # Bob flags Alice
    {:ok, flag} = Bonfire.Social.Flags.flag(bob, alice.id)

    # Check admin flags view
    conn(user: me, account: account)
    |> visit("/settings/instance/flags")
    |> assert_has("article")
  end

  test "Non-admin user cannot see instance flags page", %{
    conn: conn,
    me: me,
    account: account,
    alice: alice,
    bob: bob
  } do
    # Bob flags Alice's post
    content = "secret flagged post"
    attrs = %{post_content: %{html_body: content}}
    assert {:ok, post} = Posts.publish(current_user: alice, post_attrs: attrs, boundary: "local")
    {:ok, _flag} = Bonfire.Social.Flags.flag(bob, post.id)

    # Non-admin user visits instance flags page
    conn
    |> visit("/settings/instance/flags")
    |> refute_has("div[data-role=flagged_by]")
    |> refute_has("article", text: content)
  end

  # a custom instance role: a circle granted only `:mediate` on the instance permission list (`declare_instance_tab(:flags, access: [edit: :mediate])` on `Bonfire.UI.Moderation.FlagsLive`)
  test "A user whose role holds only :mediate sees the instance flags page", %{
    account: account,
    alice: alice,
    bob: bob
  } do
    # the setup already holds 4 profiles in the account, the default per-account cap of 4, and the mediator is a 5th
    Process.put([:bonfire_me, Bonfire.Me.Users, :max_per_account], 5)

    content = "flagged post for mediators"
    attrs = %{post_content: %{html_body: content}}
    assert {:ok, post} = Posts.publish(current_user: alice, post_attrs: attrs, boundary: "local")
    {:ok, _flag} = Bonfire.Social.Flags.flag(bob, post.id)

    mediator = Bonfire.Me.Fake.instance_role!(fake_user!(account), :mediate)

    conn(user: mediator, account: account)
    |> visit("/settings/instance/flags")
    |> assert_path("/settings/instance/flags")
    |> assert_has("article", text: content)
  end

  test "Moderator action menus appear for admin on flagged items in instance flags", %{
    account: account,
    alice: alice,
    bob: bob
  } do
    admin_account = fake_account!()
    admin = fake_admin!(admin_account)

    # Alice creates a post and Bob flags it
    content = "post with mod actions"
    attrs = %{post_content: %{html_body: content}}
    assert {:ok, post} = Posts.publish(current_user: alice, post_attrs: attrs, boundary: "local")
    {:ok, _flag} = Bonfire.Social.Flags.flag(bob, post.id)

    # Admin visits instance flags page and sees moderation action menus
    conn(user: admin, account: admin_account)
    |> visit("/settings/instance/flags")
    |> assert_has("article", text: content)
    |> assert_has("button", text: "Mediate")
    |> assert_has("button", text: "Take action")
  end

  test "Take action menu says 'Block or unblock' for a flagged user who is blocked instance-wide",
       %{
         alice: alice,
         bob: bob
       } do
    admin_account = fake_account!()
    admin = fake_admin!(admin_account)

    content = "post by a blocked user"
    attrs = %{post_content: %{html_body: content}}
    assert {:ok, post} = Posts.publish(current_user: alice, post_attrs: attrs, boundary: "local")
    {:ok, _flag} = Bonfire.Social.Flags.flag(bob, post.id)

    assert {:ok, _} =
             Bonfire.Boundaries.Blocks.block(alice, :block,
               scope: :instance_wide,
               skip_boundary_check: true
             )

    conn(user: admin, account: admin_account)
    |> visit("/settings/instance/flags")
    |> assert_has("article", text: content)
    |> assert_has("[data-role=block_modal]", text: "Block or unblock #{alice.profile.name}")
  end

  test "Take action menu says 'Block or unblock' for a flagged user who is not blocked", %{
    alice: alice,
    bob: bob
  } do
    admin_account = fake_account!()
    admin = fake_admin!(admin_account)

    content = "post by an unblocked user"
    attrs = %{post_content: %{html_body: content}}
    assert {:ok, post} = Posts.publish(current_user: alice, post_attrs: attrs, boundary: "local")
    {:ok, _flag} = Bonfire.Social.Flags.flag(bob, post.id)

    conn(user: admin, account: admin_account)
    |> visit("/settings/instance/flags")
    |> assert_has("article", text: content)
    |> assert_has("[data-role=block_modal]", text: "Block or unblock #{alice.profile.name}")
  end
end
