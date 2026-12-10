enum AppRoutes {
  splash(name: "splash"),
  login(name: "login"),
  oneTimePassword(name: "oneTimePassword"),
  home(name: "home");

  final String name;

  const AppRoutes({required this.name});
}
