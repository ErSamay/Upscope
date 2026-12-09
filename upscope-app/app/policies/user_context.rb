# What Pundit passes to every policy: the user, the current account and their membership in it.
UserContext = Data.define(:user, :account, :membership)
