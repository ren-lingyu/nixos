{
  hosts,
  users,
  features,
}:
hosts.spaceship {
  features.shell = features.shell { };

  users."1000" = users.minimal {
    username = "lingyu";
    features.shell = features.shell { };
  };
}
