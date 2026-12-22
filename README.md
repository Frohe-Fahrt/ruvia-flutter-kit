# ruvia_kit

The shared Flutter package of the RUVIA apps: the design system, the GraphQL client, sign-in by email code or, for drivers, by username and password, the area map, the address field and the frame of a signed-in app. The portal, the driver app and the passenger app use it; `example/` shows it on its own.

| Part | What it gives an app |
| --- | --- |
| Design system | `themeData` and `darkThemeData`, `RuviaColors` and `RuviaTextStyles` as theme extensions, `Palette` (with `star`, the colour of a star given), spacing, radius and size constants, Poppins in four weights, the components `Spinner`, `RuviaButton` (primary, secondary, ghost, danger and emergency), `RuviaButtonRow`, `RuviaBesideOrBelow`, `RuviaField` (also hidden, for a password), `RuviaSegmentedChoice`, `RuviaCard`, `RuviaStopDot` and `RuviaLogo`, and `emailBreakingOnlyBeforeAt`, which keeps an email in a text from wrapping anywhere but before its "@". |
| Theme choice | `RuviaThemeModeChoice`: Light, Dark or System, the choice kept on the device by `ThemeModeStore` and held by the core cubit `ThemeModeCubit`. System, the default, follows the device. |
| GraphQL client | `GraphqlService`: the access token on every request, the session refreshed before it expires, typed errors (`RuviaApiError`, one class per error code the API answers with). |
| Repos | `AuthRepo` (sign-in code, sign-in, sign-in with a username and a password, sign-out) and `ViewerRepo` (`me`: the signed-in `User` with their roles and, for a driver who signs in with a password, their username and maybe no email; a `Role` is platform admin, dispatcher or driver, and a passenger has none). |
| Sign-in | The core cubit `ViewerCubit`, the screen cubits `LoginCubit` and `OneTimePasswordCubit`, and the `LoginScreen` and `OneTimePasswordScreen`; the session kept in secure storage. |
| Area map | `RuviaAreaMap`: OpenFreeMap through MapLibre, with service areas as outlined surfaces (`RuviaMapArea`, in order, faulty or there at certain times only, each with an optional name in its middle), places to point at (`RuviaMapPoint`) and a trip's pick-up and drop-off or vehicles (`RuviaMapMarker`), each with an optional label such as a plate. |
| Address field | `RuviaAddressField`: finds a `RuviaPlace` as the user types its address, or on `RuviaPlacePicker`, a map with a pin; both ask the app's `RuviaAddressSearch`. |
| Time and day fields | `RuviaTimeField` and `RuviaDateField`: on a phone a field that opens `RuviaWheelSheet`, wheels in a bottom sheet; at a desk a time typed and a day in Material's calendar dialog, with buttons for today, tomorrow and the day after. `package:ruvia_kit/testing.dart` sets them in an app's tests. |
| App frame | `RuviaAppShell`: the parts of a signed-in app and the navigation between them, at the bottom on a phone and on top in a wider window. `RuviaPage`: a page inside it, with its main action pinned to the bottom on a phone. |
| Announcements | `RuviaAnnouncementBanner`: a notice of the control centre as passengers see it, a restriction on gold with a warning sign and anything else on grey with an i, with the services it names and until when it shows, and a button to hide it when the app passes one; `AnnouncementKind`, its kind as the API sends it. |
| Needs | `PassengerNeed`: what a passenger needs on a ride as the API sends it, with its name, its icon, the five choices of a profile and the four of a ride (without the wheelchair, which a ride counts in its wheelchairs), and `ofRide`, which puts a carried wheelchair first; `RuviaNeedChoice`, the needs to choose from as checkbox rows; `RuviaNeedChips`, a ride's needs to read as grey pills. |
| Ratings | `RuviaStarChoice`, five stars to rate with, each a tap target of 52, „2 von 5 Sternen“ below once some are given and a screen reader hearing them as a group of choices; `RuviaStars`, a rating of so many stars out of five to read, which a screen reader hears as „4 von 5 Sternen“; `RuviaStar`, one star, given, not given, or outlined in the star colour where it stands for stars. |
| Accessibility | `expectAccessibleInEveryMode` from `package:ruvia_kit/testing.dart`: checks a screen as WCAG 2.1 AA asks, in light and dark and with text at 200 %. |
| Copy | `RuviaKitLocalizations`, English and German. |

The kit follows the apps' Flutter conventions (`flutter-conventions-guide`), with fahrtenfinder_dashboard as the template: three cubit tiers, `mainCommon`, `Constants`, go_router. The kit has no app of its own, so its screen cubits take the app's `MainCubit` through the interface `RuviaMainCubit`, and its screens hand navigation back to the app through callbacks.

## Use it in an app

Add the kit as a git dependency, pinned to a tag:

```yaml
dependencies:
  ruvia_kit:
    git:
      url: git@github.com:Frohe-Fahrt/ruvia-flutter-kit.git
      ref: v0.17.0
```

The app's `MainCubit` implements `RuviaMainCubit`: it holds `authRepo`, `viewerRepo` and `viewerCubit`, and `updateAuthenticated` marks the app signed in. It also does what the dashboard's `MainCubit` does: `appStarted` restores the stored session and loads the viewer, `logout` signs out, and a session that ends without a logout (`graphqlService.sessionChanges` emits null) signs the app out with a notice. `example/lib/logic/cubit/main_cubit.dart` is the template.

`mainCommon` starts the app through the kit, which creates the one `GraphqlService`, then provides the cubits in tier order:

```dart
Future<void> mainCommon({required String flavor}) async {
  Constants.apiEnvironment = RuviaApiEnvironment.fromParameter(flavor, audience: RuviaAudience.driver);
  final GraphqlService graphqlService = startRuviaApp(Constants.apiEnvironment!);
  final AuthRepo authRepo = AuthRepo(graphqlService);
  final ViewerRepo viewerRepo = ViewerRepo(graphqlService);
  final ThemeModeStore themeModeStore = await ThemeModeStore.open();

  runApp(
    MultiBlocProvider(
      providers: [
        BlocProvider<ThemeModeCubit>(create: (ctx) => ThemeModeCubit(themeModeStore: themeModeStore)..init()),
        BlocProvider<ViewerCubit>(create: (ctx) => ViewerCubit()),
        BlocProvider<MainCubit>(
          create: (ctx) => MainCubit(authRepo: authRepo, viewerRepo: viewerRepo, viewerCubit: BlocProvider.of<ViewerCubit>(ctx)),
        ),
        BlocProvider<LoginCubit>(create: (ctx) => LoginCubit(mainCubit: BlocProvider.of<MainCubit>(ctx))),
        BlocProvider<OneTimePasswordCubit>(create: (ctx) => OneTimePasswordCubit(mainCubit: BlocProvider.of<MainCubit>(ctx))),
      ],
      child: const MyApp(),
    ),
  );
}
```

`MyApp` gives the theme, the theme chosen and the kit's localizations to `MaterialApp.router`, and the routes hand the screens their way on:

```dart
BlocBuilder<ThemeModeCubit, ThemeModeState>(
  builder: (context, themeModeState) => MaterialApp.router(
    routerConfig: routerConfig,
    theme: themeData,
    darkTheme: darkThemeData,
    themeMode: themeModeState.themeMode,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      RuviaKitLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
  ),
);

LoginScreen(
  sessionExpired: context.read<MainCubit>().state.sessionExpired,
  onCodeSent: () => context.pushNamed(AppRoutes.oneTimePassword.name),
  // The driver app only: offers "With username" beside "With email".
  onSignedInWithPassword: () => context.goNamed(AppRoutes.home.name),
);
OneTimePasswordScreen(
  onSignedIn: () => context.goNamed(AppRoutes.home.name),
  onChangeEmail: () => context.pop(),
);
```

- `ThemeModeStore.open()` reads the choice before the first frame, so the app opens in the theme chosen; a browser that keeps nothing still opens, in the device's theme. The app puts `RuviaThemeModeChoice` under its own heading (`RuviaKitLocalizations.themeModeTitle`, "Appearance"), such as on its profile page, and the choice applies at once. The area maps read the theme, so they follow it.
- `LoginScreen` sends the code, sets up the `OneTimePasswordCubit` and calls `onCodeSent`. `OneTimePasswordScreen` signs in, loads the viewer into the `ViewerCubit`, calls `mainCubit.updateAuthenticated(value: true)`, then `onSignedIn`.
- With `onSignedInWithPassword`, `LoginScreen` offers "With email" and "With username". With the username it asks for the username and the password from the control centre, signs in at once, loads the viewer, marks the app signed in and calls `onSignedInWithPassword`. Only the driver API takes passwords, so only the driver app passes it. A wrong username or password says so under the password; a username locked by wrong passwords says how long to wait, in minutes up to an hour and in hours beyond, from the API's `retryAfter`. `LoginCubit.state.usesPassword` keeps the way chosen while the app runs.
- `OneTimePasswordCubit.state.codeExpiresAt` is set when a code is sent and cleared once signed in: the app's router opens the code route only while it is set, as `example/lib/config/go_router.dart` does.
- Each app talks to its own API: `/api/portal`, `/api/driver` or `/api/passenger`. A user who may not use that API gets "This code does not match", as the API refuses the sign-in.
- When the API refuses to refresh the session, and no other tab of the browser stored a refresh of it, `GraphqlService` ends it and `sessionChanges` emits null; the app's `MainCubit` signs out, and the login says the session has ended.

## Starting an app

Every RUVIA app starts the same way, so the address of its API and the order of its first steps live here once.

- **Flavors.** An entry file per flavor calls `mainCommon(flavor: ...)` and nothing else: `main_stg.dart` passes `"stg"`, `main_prod.dart` `"prod"`, and a development entry `"local"`. `RuviaFlavor.fromParameter` refuses any other name. The mobile apps build the native flavors `stg` and `prod` (Android `productFlavors`, iOS schemes of the same names): `flutter run --flavor stg --target lib/main_stg.dart`.
- **Environment.** `RuviaApiEnvironment.fromParameter(flavor, audience: ...)` gives the API of the app's audience (`RuviaAudience.portal`, `driver` or `passenger`):

  | Flavor | API |
  | --- | --- |
  | `local` | `http://localhost:4000/api/<audience>` |
  | `stg` | `https://ruvia-api-stg.fly.dev/api/<audience>` |
  | `prod` | none yet: the build names it with `--dart-define=RUVIA_API_URL=<url>`, or stops at startup |

  `--dart-define=RUVIA_API_URL=<url>` overrides the address for every flavor, for example a staging build against a local API. The Android emulator reaches the developer's machine at `10.0.2.2`, not `localhost`.
- **Startup order.** `startRuviaApp(environment)` comes first in `mainCommon`: it reads the address (a production build without one stops here), points the kit at it, gives the web build addresses without a `#`, initialises the Flutter binding and returns the `GraphqlService` every repo is made with. An app that used `usePathUrlStrategy` itself drops that call.

## The area map

`RuviaAreaMap(areas: [...], points: [...], markers: [...])` fills the space it is given. It draws OpenFreeMap's Positron style, Fiord in the dark theme, and frames every area, point and marker above the map data's credit, bottom right; a single place it frames at street level. With nothing to frame it shows its `center` at street level, or Germany. Zoom buttons sit top right. In a browser the credit is folded behind an (i) in the bottom right, which opens "OpenFreeMap © OpenMapTiles Data from OpenStreetMap" with a link on each name and turns dark with the theme; OpenStreetMap's attribution guidelines allow that on an interactive map. In an app MapLibre shows its own (i). On the web the mouse wheel scrolls the page, and the buttons and a double click zoom; a map with `fillsScreen` has no page around it, so the wheel zooms it and its corners are square. `onCenterIdle` hears the centre and the zoom each time the map comes to rest. A marker's `label`, such as a vehicle's plate, is written to its right, and the frame leaves room for it. With a `frameKey` the map frames its shapes the first time it has any and again only when the key changes, so markers that move with every poll keep the view the user zoomed to; pass the key of what is shown, such as the selected ride. A marker with an `id` takes taps: `onMarkerTap` hears its id, such as the shift a vehicle drives, and in a browser the pointer turns into a hand over it. The keyboard reaches the zoom buttons and the (i); the map itself takes no stop of Tab, since no key moves it. To draw an area, use `RuviaAreaSketchMap`.

```dart
SizedBox(
  height: 320,
  child: RuviaAreaMap(
    areas: [
      RuviaMapArea(geometry: feature.geometry),
      RuviaMapArea(geometry: faulty.geometry, type: RuviaMapAreaType.faulty),
    ],
    points: [RuviaMapPoint(latitude: 53.41, longitude: 12.03)],
    markers: [
      RuviaMapMarker(latitude: 53.3268, longitude: 11.4999, type: RuviaMapMarkerType.pickUp),
      RuviaMapMarker(latitude: 53.2797, longitude: 11.5647, type: RuviaMapMarkerType.dropOff),
      RuviaMapMarker(latitude: 53.3000, longitude: 11.5300, type: RuviaMapMarkerType.vehicle, label: "LUP-RB 101"),
    ],
    frameKey: selectedRideId,
  ),
);
```

- An area's `geometry` is a GeoJSON Polygon or MultiPolygon in WGS 84, as the API gives it. A regular area is a surface in primary with a solid outline; a faulty one is in error with a dashed outline; a timed one, such as a part of a service area for the evening, is in gold with a dashed outline in ink, and the map is clear inside it as inside a regular one; a point is a ring in error.
- An area's `label`, such as a fare zone's name, is written in ink on a halo of the surface in the area's largest polygon: at the centroid of its outer ring where that lies on the polygon, else in the middle of the polygon's widest stretch along that line of latitude, such as for a zone that rings a town. Names that would overlap stay hidden until the map is zoomed in. A pick-up is a green dot, a drop-off an ink dot with a light centre, both ringed in the surface colour.
- The outlines are drawn from the rings themselves, so a polygon that crosses itself into no area at all, which MapLibre would drop as a surface, still shows.
- On iOS the map needs iOS 15.5 (`platform :ios, '15.5'` in the app's Podfile, and the same deployment target in Xcode). On the web it is maplibre-gl-js, which the plugin loads from unpkg.com, and the tiles come from tiles.openfreemap.org: a Content-Security-Policy must allow both.
- Widget tests have no native map: `addTearDown(useMapPlaceholder())` from `package:ruvia_kit/testing.dart` makes every map an empty box.

## Drawing an area

`RuviaAreaSketch` is an area drawn point by point: closed surfaces (`RuviaSketchPart`) and, last, at most one line still being drawn. Each change returns a new sketch: `addPoint`, `close` (from three points), `removeLastPoint`, `movePoint`, `insertPoint`, `removePoint` (a surface keeps three), `removePart`. `toGeometry()` gives the closed surfaces as a GeoJSON MultiPolygon for the API; `RuviaAreaSketch.fromGeometry(geometry)` reads an area back to change it, and is null for one with a hole or with more than `maxPoints` points (500), which is better traced over as a guide.

`RuviaAreaSketchMap` shows the sketch with a handle on each point and in the middle of each side, and tells what the user did; the caller changes the sketch and passes it back:

```dart
RuviaAreaSketchMap(
  sketch: sketch,
  selected: selectedVertex,
  guides: [RuviaMapArea(geometry: oldArea)],
  problems: crossings,
  faulty: crossings.isNotEmpty,
  focus: foundTown,
  onMapTap: (point) => setSketch(sketch.addPoint(point)),
  onVertexTap: (vertex) => sketch.isStartOfDrawing(vertex) ? setSketch(sketch.close()) : select(vertex),
  onVertexMoved: (vertex, point) => setSketch(sketch.movePoint(vertex, point)),
  onMidpointTap: (after, point) => setSketch(sketch.insertPoint(after, point)),
);
```

- A click off the handles is `onMapTap`; a click on a point is `onVertexTap`. Dragging a point reports `onVertexMoved` at every step. The middle of a side is `onMidpointTap` when clicked; dragged, it is `onMidpointTap` at the start and then `onVertexMoved` of the new point.
- The first point of the line being drawn is mint and larger, as a click on it closes the line; the selected point is filled. While a line is drawn, a dashed line runs from its last point to the mouse.
- `guides` show dashed and muted under the sketch, each with its `label` in its middle, muted too; a guide of type `faulty`, such as an area the sketch must not overlap, shows in error. `problems` show as rings in error, and `faulty` draws the sketch in error. The map frames the sketch and the guides when its style has loaded, else goes to `focus` or shows Germany, and flies to `focus` whenever it changes.
- It fills its constraints and the mouse wheel zooms it, so it belongs where no page scrolls around it, such as a dialog. A double click sets two points rather than zooming. Feature drags work with a mouse and a finger in the browser. A click on the zoom buttons or the (i) and its credit sets no point: in a browser these overlays keep their clicks from the map below.

## The address field

The kit knows no operation of an app's API. The app hands its address lookups over as a `RuviaAddressSearch`, usually a repo of its own:

```dart
class TripAddressSearch implements RuviaAddressSearch {
  @override
  Future<List<RuviaPlace>> addressSuggestions(String text) => tripRepo.addressSuggestions(serviceId, text);

  @override
  Future<RuviaPlace> addressAt(double latitude, double longitude) => tripRepo.addressAt(latitude, longitude);
}

RuviaAddressField(
  label: "Abholort",
  search: addressSearch,
  mapTitle: "Abholort auf der Karte",
  place: pickUp,
  mapStart: dropOff,
  onChanged: (place) => cubit.updatePickUp(place),
);
```

- Typing asks `addressSuggestions` once it pauses for 300 ms, for 3 characters or more; an answer for text changed meanwhile is dropped. The suggestions show under the field; a tap or Enter takes one. Text typed after a choice takes it back, and `onChanged` hears `null`.
- The map button opens `RuviaPlacePicker`, a full-screen map with a pin in its centre that starts at the field's place, else at `mapStart`, else over Germany. Each time the map rests close enough (zoom 14 or nearer) it asks `addressAt` for the address under the pin; "Diesen Ort nehmen" takes it. A point with no address near it (`OutsideAreaError`) cannot be taken. `RuviaPlacePicker.show(...)` opens it on its own, too.
- A new `place` from the app, such as after pick-up and drop-off were swapped, replaces the field's text.
- Errors read from the kit's copy: no connection, address search unavailable (`ServiceUnavailableError`), no address near, or a failed search.

## Time and day fields

On a phone a time or a day is picked on wheels; an app used at a desk types the time (`typed: true`) and picks the day in Material's calendar dialog (`calendar: true`). The field holds its value as text in a `TextEditingController`, so a form reads it like any other field:

```dart
RuviaTimeField(
  label: "Ende",
  controller: endController,
  initialTime: RuviaTimeField.parse(startController.text),
  clearable: true,
  onChanged: (text) => cubit.updateEnd(text),
);

RuviaDateField(
  label: "Gilt bis",
  controller: lastDayController,
  firstDate: firstDay,
  lastDate: firstDay.add(const Duration(days: 365)),
  initialDate: firstDay,
  onChanged: (text) => cubit.updateLastDay(RuviaDateField.parse(context, text)),
);
```

- A tap, Enter or Space opens the wheels on the field's value, else on `initialTime` or `initialDate`; "Übernehmen" writes the value and calls `onChanged`, closing the sheet changes nothing. The time is written "HH:MM", the day as the language writes dates short ("4.1.2027"); `parse` and `format` read and write both.
- Minutes move in steps of five. A time already off that step opens in steps of one.
- An empty field shows "--:--" or the language's "tt.mm.jjjj"; a screen reader hears "Uhrzeit wählen" or "Tag wählen". `clearable` adds a button that empties it; `dense` leaves out the label and the line below, for a row of a table. A box too narrow for the icon beside the whole text leaves the icon out.
- A `typed` time field takes "14:30", and also "14.30", "1430", "930" or "9", and calls `onChanged` with "HH:MM" as soon as what is typed names a time, else with the text itself, so a form can say it is wrong. When the field loses the focus or Enter is pressed, it writes the time as "HH:MM". It takes digits, a colon and a point only.
- A `calendar` day field opens `showDatePicker` on the field's day, within `firstDate` and `lastDate`, titled with the label; "OK" writes the day. `quickDays` adds three buttons below the field, Heute, Morgen and Übermorgen with their days, each of them only within `firstDate` and `lastDate`; the one the field holds is marked. They need about 300 wide: beside another field, leave `quickDays` out and put `RuviaQuickDays(controller: ..., onChanged: ...)` below both.
- The wheels turn under a finger, a trackpad and a mouse dragging them.
- `RuviaWheelSheet.showTime(context, title: ..., initial: ...)` and `showDate(context, title: ..., initial: ..., first: ..., last: ...)` open the sheet on their own and return the `TimeOfDay` or the day taken, or `null`.
- In tests, `pickRuviaTime(tester, find.byKey(...), 18, 30)`, `pickRuviaDate(tester, finder, DateTime(2026, 12, 24))` and `clearRuviaField(tester, finder)` from `package:ruvia_kit/testing.dart` set a field as a user does: they type a typed time, turn the wheels, or type the day into the calendar's input and press "OK".

## Accessibility

The kit's components and screens meet WCAG 2.1 AA, and an app's tests check its own screens the same way:

```dart
testWidgets("passes the accessibility checks in light and dark, and with text at 200 %", (tester) async {
  await expectAccessibleInEveryMode(tester, (theme) => pumpScreen(tester, theme: theme));
});
```

| Check | What fails it |
| --- | --- |
| Every tap target has a name (WCAG 4.1.2) | an icon button without a tooltip, a `GestureDetector` around an icon |
| Every tap target takes the keyboard's focus (2.1.1) | a `GestureDetector` instead of an `InkWell`, a `Semantics(onTap:, excludeSemantics: true)` around an `InkWell`, which hides its focus |
| Text reads at 4.5:1, large text at 3:1 (1.4.3), measured on the screen around each text shown, also in a card, row or notice read as one | text in a fixed colour of one theme, grey on grey, white on a light red |
| Nothing overflows with text at 200 % (1.4.4) | a fixed height around text, a `Row` of texts without `Flexible`, a `Row` of a line and its button |
| Every stop of Tab shows the focus (2.4.7), in the light theme | an `InkWell` row without `RuviaFocusRing`, a button whose style sets a `side` that stays the same when focused, a field drawn without a border |

- `pumpScreen` takes the theme to build with; the check pumps it light, dark, then light with text at 200 %. A sheet or dialog takes its colours as it opens, so the callback opens it again each time.
- A modal barrier and a sheet's drag handle are no tap targets: Escape closes the sheet. A logo is an image, whose colours WCAG leaves free; so is the text of a disabled control, a text hidden from the screen reader and the values a wheel shows faded around the one it stands on.
- `expectAccessible(tester)` checks the screen as it stands, `useLargeText(tester)` sets text to 200 % until the test ends.
- The checks see a text that runs over its box, not one cut short inside it. `expectTextWhole(tester, finder)` fails every text in `finder` that ends in „…“, runs past its width on a line that may not wrap, or is lower than its lines; run it after `useRuviaFonts(tester)` and `useLargeText(tester)` on a phone's width, since the test font is wider than Poppins and cuts what fits. Fixed copy (a day, a tab, a choice, a hint) shows whole at 200 % (1.4.4); data a list shortens, such as a name, shows whole on its own page.
- A tap row of its own: `MergeSemantics(Semantics(label: ..., checked: ..., child: InkWell(onTap: ..., child: ExcludeSemantics(child: ...))))`: one node with its name, its state and the `InkWell`'s focus.
- A `RuviaButton` whose label needs what it acts on takes `semanticsLabel`, „„Glätte“ bearbeiten“ for „Bearbeiten“; a `Semantics(excludeSemantics: true)` around it would hide its focus.
- `test/config/ruvia_colors_test.dart` keeps the colour roles at 4.5:1 for text and 3:1 for the edges of controls on every ground they are drawn on.
- The keyboard's focus shows as `RuviaFocusRing` (2.4.7), 2 px of primary 2 px off the control: `RuviaButton`, the shell's navigation and, through the theme, every `IconButton` draw it. The theme rings every Material button on its own edge. Wrap a control of your own in `RuviaFocusRing`, and a filled button too, whose edge would vanish in its fill; a button whose style sets its own `side` passes it on, `side: RuviaFocusRing.side(colors, otherwise: BorderSide(color: colors.lineStrong))`. `expectFocusVisible(tester)` presses Tab through the screen as it stands and names each stop that shows none.
- `RuviaSegmentedChoice` stacks its options, each across the track, where a label no longer fits its share of the width, and a `RuviaField`'s hint wraps onto more lines.
- A line and its button, or a day and its state, go in `RuviaBesideOrBelow`: side by side while every word of the line fits beside the whole button, the line wrapping there; below it with large text, where a `Row` runs over the edge (1.4.4). Buttons of equal weight go in `RuviaButtonRow`.
- On a phone `RuviaPage` keeps the keyboard's focus in its content, also what is scrolled below, before its pinned action (2.4.3).

## How the session works

```mermaid
sequenceDiagram
  participant App
  participant Service as GraphqlService
  participant API as RUVIA API
  App->>Service: performQuery(me)
  alt access token expires within 30 s
    alt another tab stored a refresh of this sign-in
      Service->>Service: take it over, emit it on sessionChanges
    else
      Service->>API: refreshSession(refreshToken)
      API-->>Service: new access and refresh token
      Service->>Service: store the session, emit it on sessionChanges
    end
  end
  Service->>API: me, Authorization: Bearer access token
  alt UnauthenticatedError
    Service->>API: refreshSession, once, or take over another tab's refresh
    Service->>API: me again
  end
  API-->>Service: data, or errors with extensions.errorCode
  Service-->>App: QueryResult, or a RuviaApiError
```

- One refresh runs at a time; requests that need it wait for it. Refresh tokens are single-use, so two refreshes at once would end the session.
- A refresh outlives the request timeout: the API has replaced the tokens by then, so only its late answer holds the ones that work. The requests waiting for it throw `NetworkError` after `requestTimeout`, later ones wait for the same refresh, and its answer is stored whenever it comes. After `refreshTimeout` (1 minute) without one, the next refresh may start. An answer that never arrives, because the connection broke after the API had exchanged the token, still ends the session at the next refresh.
- `InvalidRefreshTokenError` on a refresh that no other tab made ends the session: it is removed from storage, unless another sign-in is stored by then, `sessionChanges` emits null and the request throws `SessionExpiredError`.
- Tabs of one browser share the stored session, and when one refreshes, the other's refresh token stops working. So before a refresh, and once more `handoverWait` (1 s) after a refused one, the service reads the stored session: one that another tab refreshed from the same sign-in, `Session.signInId`, it takes over without asking the API, and the tabs stay signed in. A tab refused while another sign-in is stored ends its own session and leaves that one stored. `startSession` gives every sign-in a `signInId` of its own, refreshes keep it, and `restoreSession` gives one to a session a kit before 0.57.2 stored without: a tab never takes over the session of someone else who signed in in another tab.
- A request sent with a session whose answer comes after that session ended, by `endSession` or a refused refresh, throws `SessionExpiredError` in place of its data or its error: the answer belongs to whoever was signed in, so the next user on the device never sees it, even after signing in meanwhile. A request sent without a session, such as a sign-in, keeps its answer.
- What a session that ended leaves running does not reach the next session either: a refresh that answers afterwards starts no session and ends none, and a request refused afterwards is not sent again with the next user's token. The stored session changes one step after the other, so a session still being stored when it ends is deleted after that, not left for whoever opens the app next.
- A request waits `requestTimeout` (15 s) for its answer. A query that gets none is sent twice more, two seconds apart, then throws `NetworkError`. A mutation is sent once: sending a code twice is not harmless. An answer that comes after the timeout is dropped, except a refresh's.
- Every `extensions.errorCode` of the API has its `RuviaApiError` subclass in `lib/logic/exceptions.dart`; an unknown code becomes `UnhandledError`.

## Design tokens

`design/tokens.json` is the token file of the approved design system ([design system](https://claude.ai/artifact/L4jkYq6uewvSwG4gfFQt3A), [example screens](https://claude.ai/artifact/UT4T7XbaBDvGLJGFuqyCNv)). `lib/config/` mirrors it in Dart, and `test/config/design_tokens_test.dart` compares every colour, shadow, type style, spacing, radius and size with it. A design change replaces `design/tokens.json` first, then the Dart side until the test passes.

Poppins (Regular, Medium, SemiBold, Bold) comes from [google/fonts](https://github.com/google/fonts/tree/main/ofl/poppins) under the SIL Open Font License, `assets/fonts/OFL.txt`. Each weight is its own family, so a style sets its weight by its font family.

## Run the example

The example is built like an app: `main.dart` (the local API) and `main_stg.dart` (staging) call `mainCommon`, and `MainCubit`, go_router and the global `BlocObserver` follow the dashboard. It signs in to the passenger API and shows who signed in.

Start the API first (`mix phx.server` in ruvia-api, port 4000); in development it writes each sign-in code to its log.

```bash
cd example
flutter run -d ios
flutter run -d ios --target=lib/main_stg.dart
```

`--dart-define=RUVIA_API_URL=...` points either flavor at another API, in the browser too.

## Develop

```bash
flutter pub get
flutter gen-l10n          # after editing lib/l10n/app_en.arb or app_de.arb
flutter analyze
dart format --line-length 160 lib test
flutter test
flutter test --platform chrome test/logic/services/ruvia_startup_web_test.dart test/config/theme_data_web_test.dart test/presentation/components/map/ruvia_map_geojson_test.dart   # what only a browser shows, such as the mask clipped with numbers that are doubles there
```

`lib/l10n/app_en.arb` is the source of the copy; `app_de.arb` holds the German. The generated `ruvia_kit_localizations*.dart` files are committed.

## Release

1. Add the version's entry to `CHANGELOG.md` and set `version` in `pubspec.yaml`.
2. Merge to `main`, then tag the merge commit `vX.Y.Z` and push the tag.
3. Raise the `ref` in each app.
