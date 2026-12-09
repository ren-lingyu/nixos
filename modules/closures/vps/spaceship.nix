{
  hosts,
  users,
  features,
}:
hosts.spaceship {
  features.shell = features.shell { };

  users.primary = users.minimal {
    username = "lingyu";
    features.shell = features.shell { };
  };
}
