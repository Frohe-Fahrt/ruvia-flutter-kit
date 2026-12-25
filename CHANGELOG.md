# Changelog

## 0.58.0

An address field brings its suggestions back, and an app can start a phone call.

- `RuviaAddressField` looks its text up again once it takes the focus back while no place is chosen. Before, text that was typed and left without a choice, such as after the form said "Bitte ein Ziel aus den Vorschlägen wählen", showed no suggestions on a click into the field: one had to change the text. A field whose place is chosen asks for nothing on focus.
- New `RuviaPhoneService`: `dialUri(phone)` gives the `tel:` address of a number as people write it, and `call(phone)` asks the device to dial it and answers false when it started nothing. Tests replace `RuviaPhoneService.debugOpenLink`. The driver app has the same service as `PhoneService` and can move to this one.
- Nothing is removed. Apps go from 0.57.4 straight to this version.

## 0.57.4

A session refresh that is answered late no longer signs the user out, and an answer that comes late no longer throws an error the app cannot catch.

- `GraphqlService` left the request timeout to the graphql package, which keeps listening after its timeout. An answer that came later, say after a laptop woke up or on a slow network, completed a future that had already failed, and the app's zone got `Bad state: Future already completed` as an uncaught error, one per late answer: in the browser console of every app, and in any error reporting. `GraphqlService` now times requests out itself and turns graphql's timeout off, so a late answer is dropped quietly. A query that got no answer is still sent twice more, and throws `NetworkError` as before.
- A refresh whose answer took longer than the request timeout (15 s) was dropped, and the next request sent the same refresh token again. The API had exchanged it already, refused it, and the user was signed out. The refresh now goes on when the requests waiting for it give up, no second one starts meanwhile, and its late answer is kept: the user stays signed in. After `GraphqlService.refreshTimeout` (1 minute) without an answer the next refresh may start.
- A sign-out while a refresh was still storing its session could leave that session stored in the browser, and the next one to open the app was signed in with it. The stored session now changes one step after the other, and a session that ended meanwhile is no longer announced on `sessionChanges`.
- A session that starts after another one ended no longer waits for a refresh of the ended one.
- `GraphqlService.requestTimeout` is readable; the constructor takes it as before.
- Nothing is removed. Apps go from 0.57.3 straight to this version.

## 0.57.3

A tab never takes over the session of someone else.

- `GraphqlService` compared `Session.signInId` to tell a refresh of its own sign-in from another sign-in, and two sessions without one, as kits before 0.57.2 store them, counted as the same. A tab that had restored such a session took over the one another person got by signing in in a tab still on the older kit, and went on under the first person's name with the second one's rights. `restoreSession` now gives a session without an id one and stores it, so a session without never matches: that tab ends its session, and the other one stays stored. A tab opened after that hands the refreshes of such an old session over too. Of two tabs that restore it at the same moment, one still has to sign in once more, as before 0.57.2.
- `startSession` gives every session a new `signInId`, also one that already carries one, as only sign-ins start a session.
- Nothing is removed. Apps go from 0.57.1 straight to this version.

## 0.57.2

The area map does less while vehicles move, and a second tab no longer signs the first one out.

- `RuviaAreaMap` stepped its glides with a ticker. A ticker asks Flutter for a frame at every frame of the screen, up to 120 a second, and each frame draws the whole page anew, though only the map's markers move. With the portal's 15-second glide, a vehicle glides nearly all the time, so the live page kept the browser busy for as long as it was open. A timer now steps the glides, ten times a second as before, and Flutter draws nothing between the steps. In a browser stand-in for the live page, 40 vehicles gliding, the main thread spent 0.56 s a second in scripts before and 0.08 s after.
- `RuviaAreaMap` sent all its shapes to MapLibre again when any of them changed, so every poll that moved a vehicle sent the areas' polygons too, much the largest shapes, for MapLibre to cut into tiles anew. It now sends only the kinds that changed: areas, points, markers or routes. In the stand-in with a service area of 4000 corners, that is about 150 ms less work in one piece on the main thread at each poll.
- Tabs of one browser share the stored session, and a refresh token works once: when one tab refreshed, the other's next refresh was refused, and that tab ended the session and deleted it from storage, so both were signed out. `GraphqlService` now looks at the stored session before it refreshes, and once more, after `handoverWait` (1 s), when the API refuses its refresh token: a session another tab refreshed from the same sign-in it takes over. A refused tab whose stored session is another sign-in's ends its own and leaves that one stored.
- `Session.signInId` names the sign-in a session comes from. `GraphqlService.startSession` gives a session that has none an id, and refreshes keep it. A session stored by an older kit has none; tabs that share one take it over from each other all the same, and the next sign-in gets an id.
- Nothing is removed.

## 0.57.1

A disabled button's spinner shows on its grey.

- `RuviaButton` with `loading` and no `onPressed` drew its spinner in its label colour, white on a primary button, on the grey of a disabled button, where it could hardly be seen. It now spins in the muted ink of the disabled label. A loading button that keeps its `onPressed` keeps its colours.

## 0.57.0

Spinners leave room around them, and a loading button keeps its width.

- A spinner fills its whole square, so at 29 px in a 40 px button of the portal it reached almost to the button's edges. `Spinner.button()` is now 18 px, 11 px clear of a 40 px button's top and bottom, and `Spinner.inline()` is 16 px, the height of a line of body text, beside text, at a field's end and in place of a small icon. `Spinner.page()` stays 24 px.
- `RuviaButton` keeps its label laid out, unseen, under its spinner while `loading`, so it keeps its width: a button that hugged its label shrank to the spinner, and the buttons beside it moved. Screen readers still read the label once.
- Nothing is removed.

## 0.56.0

A stop place may carry the railway station whose trains RUVIA reads.

- `StopPlace.trainStation` is a `TrainStation`, its EVA number and name, or null. Only the portal's schema has the field, so `StopPlaceRepo.stopPlaceFragment` does not ask for it: the portal adds `trainStation { evaNumber name }` to its own queries, and the passenger app's stop places keep none.
- `TrainStation.toJson()` gives the API's `TrainStationInput`. Nothing is removed.

## 0.55.0

A vehicle's badge shows a car instead of a bus, as on-demand services mostly drive cars.

- The car is seen from the front: a cabin with its windscreen on a wider body, two lamps and two wheels, in the colour the bus had. The badges, their colours, sizes and tips stay as they were.
- `vehicleBusPng` and `vehicleBusSquare` are now `vehicleCarPng` and `vehicleCarSquare`, and `vehicleBadgeColors` gives `(fill:, car:)`.
- The upright layer above each vehicle type's badges is `ruvia-vehicles-calm-car`, `ruvia-vehicle-car` and so on, its images `ruvia-<type>-car`; the `-bus` layers and images are gone.

## 0.54.0

`RuviaAreaMap` draws every vehicle as a badge with a bus on it, which points the way the vehicle goes.

- A vehicle running as planned was a grey dot of 10 points, hard to tell from a town's dot on the map, and on a tour it vanished at the route's start. Now each vehicle is a round badge with a bus, ringed in the surface colour, with a soft shadow below it: on plan 24 points in primary (navy, mint in the dark theme), deviating 26 in gold with a navy bus, in trouble 26 in the error colour, each of those two on its halo as before, and a ride's own vehicle 28 in gold.
- A marker's new `heading`, in degrees clockwise from north, turns its badge into a drop whose tip points that way; the bus on it stays upright. A vehicle without one, such as one standing, keeps a round badge. The marker's GeoJSON feature carries it as the property `heading`, and a glide keeps it.
- `RuviaStopDot` and `RuviaVehicleDot` show the same badges, so a legend matches the map: on plan 16 points, deviating and in trouble 18 on a halo of 28, a ride's vehicle 18. The new `RuviaVehicleBadge` draws one at any size.
- Vehicles' labels sit further out, at 1.7 ems, beside the larger badges, and a marker with an id takes taps within 16 points of its place, up from 14.
- Each vehicle type has a badge layer and a bus layer above it, `ruvia-vehicles-calm` and `ruvia-vehicles-calm-bus`, `ruvia-vehicle` and `ruvia-vehicle-bus`, and so on; the halos keep their layers. Nothing is removed.

## 0.53.0

`RuviaAreaMap` lets a moving vehicle glide across the map instead of jumping.

- A vehicle on the live map moved only when the page fetched its new position, every 15 seconds, and then jumped up to 300 m at once. With the new `markerGlide`, a marker with an id that moves glides from where it shows to its new place, in a straight line at an even pace over that time. A move that comes during a glide glides on from where the marker is then, so the vehicle never jumps back.
- A move longer than `RuviaAreaMap.glideMaxMetres`, 2 km, still jumps: farther, a straight glide would cross the map where no road goes. Markers without an id, and every marker while the system turns animations off, still jump too.
- A glide shows its markers' way about ten times a second.
- `markerGlide` is `Duration.zero` by default, so nothing changes until an app sets it. Nothing is removed.

## 0.52.0

`RuviaAreaMap` keeps the labels of a trip's stops from running into a vehicle's or each other's.

- A vehicle's label was written over whatever lay to the right of its dot. On the live map's tour, a vehicle waiting at its stop showed „LUP-RB 209“ on top of „07:30 Uhr“, and two stops close together, as two addresses in Grabow, showed their times on top of each other. Now a vehicle's label is always written and the other labels make room for it: a pick-up's or drop-off's label that would overlap a vehicle's, or an earlier stop's, is left out until the map is zoomed in. Vehicles' labels still overlap each other, so that every plate shows.
- Each marker's GeoJSON feature carries its place in `markers` in the new property `order`; the first of a trip's stops wins where two labels meet.
- The labels of a trip's stops are in the new layer `ruvia-trip-labels`, below `ruvia-marker-labels`, which now holds only the vehicles' labels.
- Nothing is removed.

## 0.51.1

`RuviaPage` leaves alone a stop of the keyboard's focus that a page covered from the start holds (RUVIA Standard 18).

- Since 0.51.0 the page showed the stop with the focus after each frame. A page under another one from the start, as the driver app's tour under a conversation opened by its link, is never laid out, and a stop on it has no size: showing it failed with "RenderBox was not laid out". Now the page leaves such a stop alone, as there is nothing of it on screen.
- Nothing is removed.

## 0.51.0

`RuviaPage` shows each stop of Tab whole, with its ring, up or down (RUVIA Standard 18, WCAG 2.4.7 and 2.4.11).

- Flutter scrolled a stop Tab reached into sight only the way Tab went, and only to its edge. On a phone, Shift+Tab from the pinned action to the last section left that section below the action, Tab round from the action left the first section above the page's top, and a stop at the bottom showed its ring without the lower line. Now the page scrolls the least that shows the stop with the ring the kit draws around it, either way.
- When Tab passes a field in the same frame as it reaches the next stop, the field no longer scrolls the page back to its caret afterwards: the stop that has the focus once the frame is laid out is the one shown.
- The passenger app had the same in its own page since its 15th accessibility step; the driver app gets it with this release.
- Nothing is removed.

## 0.50.0

`RuviaSegmentedChoice` goes in even rows before one below the other, so the four times of a booking stay two and two on a phone (RUVIA Standard 18).

- Since 0.47.0 the options went one below the other as soon as the widest label no longer fitted its share of one row: the passenger app's „Jetzt / Abfahrt / Ankunft / Anschluss“ stood in four rows on every phone, at normal text too. Now a row holds as many as fit, in rows as even as they can be: four go two and two, five three and two. One below the other stays for labels that fit no row of two, as with text at 200 %.
- Each row shares its own width, so a shorter last row fills the track.
- Nothing is removed.

## 0.49.0

The kit's maps take no stop of Tab that shows nothing, in a browser (RUVIA Standard 18, WCAG 2.4.3 and 2.4.7).

- In a browser the map, and the elements that keep clicks on its zoom buttons and its (i) from the map below, are elements of the page, and Flutter gave each a stop of Tab: three stops on every map that showed no ring and did nothing, as on the portal's Live page. `RuviaAreaMap` and `RuviaAreaSketchMap` now leave the map out of the order of Tab, and their zoom buttons and (i) keep those elements behind them, out of it too. The buttons are the stops, with their ring, as before.
- No key moves the map, as before: its buttons zoom it.
- Nothing is removed.

## 0.48.0

A vehicle on the map can be tapped, so a dispatcher opens what it drives from the map.

- `RuviaMapMarker` takes `id`. A marker with one takes taps within 14 px of its centre, so even a calm vehicle's small dot is easy to hit; `RuviaAreaMap.onMarkerTap` hears the id. Markers without an id take no tap, as before.
- In a browser the pointer turns into a hand over a marker that takes taps.
- Nothing is removed.

## 0.47.0

Fixed copy shows whole with text at 200 % on a phone, where the kit cut it short with „…“, and a test finds a text cut short (RUVIA Standard 18, WCAG 1.4.4).

- `RuviaSegmentedChoice` sets its options one below the other, each across the track, where the widest label in its chosen weight no longer fits its share of the width, as „Dunkel“ and „System“ in a menu or „Abfahrt“, „Ankunft“ and „Anschluss“ on a phone with text at 200 %; side by side otherwise, as before. A label longer than the track wraps and the option grows with it; until now every label ended in „…“ on its one line. The choice answers its intrinsic sizes, so it stays usable in a page that fills the screen, such as the sign-in.
- A `RuviaField`'s hint wraps onto up to four lines, and the field grows with it, where it no longer fits the box's one line; until now it ended in „…“.
- `expectTextWhole(tester, finder)` from `package:ruvia_kit/testing.dart` fails every text in `finder` that ends in „…“, runs past its width on a line that may not wrap, or is lower than its lines need, and names it. `expectAccessible` does not see these, as a text cut short inside its box overflows nothing.
- `useRuviaFonts(tester)` draws the test's text in Poppins, in the kit's four weights, so a width measured in a test matches the app's; the test font draws every letter a square as wide as it is high, which cuts text that fits.
- Nothing is removed.

## 0.46.0

A button of the kit can tell a screen reader what it acts on and still take the keyboard's focus (RUVIA Standard 18, WCAG 2.4.6 and 2.1.1).

- `RuviaButton` takes `semanticsLabel`, the name a screen reader gives it in place of its label, such as „„Glätte“ bearbeiten“ for a button that shows „Bearbeiten“ in a row of notices; also while it loads. An app that wrapped the button in `Semantics(label: ..., excludeSemantics: true)` for this hid the button's focus from the screen reader, which `expectAccessible` fails.
- Nothing is removed.

## 0.45.0

A line keeps its button beside it while every word fits, and moves it below with large text instead of running over the edge (RUVIA Standard 18, WCAG 1.4.4).

- `RuviaBesideOrBelow(leading:, trailing:)`: the two side by side while the widest word of `leading` and the whole of `trailing` fit the width, `trailing` as wide as it needs and `leading` across the rest, wrapping there; otherwise `trailing` goes below `leading`, at the start, the end or the centre of the width, or across it, as `belowAlignment` says. It measures the two by their intrinsic widths, so an app needs no measuring of its own text; a `Row` runs over the edge with large text, and a `Wrap` moves the button below every line that wraps.
- A legal link of `RuviaLegalLinks` moves its mark of leaving the app below a name it no longer fits beside, as „Beförderungsbedingungen“ with text at 200 % on a phone, and keeps the name whole; until now the link ran over the edge. A name longer than the width wraps.
- Nothing is removed.

## 0.44.0

The accessibility checks measure the contrast of every text shown, so a screen whose text reads too faint inside a card, a row or a notice fails (RUVIA Standard 18, WCAG 1.4.3).

- `expectAccessible` (and with it `expectAccessibleInEveryMode`) measures each text on the screen where it is drawn, around its glyphs: 4.5:1, or 3:1 for text of 18 pt, or 14 pt in bold, with the text scale applied. Flutter's own check measures a text only when a node of the screen reader holds it alone, so it left out every text read as one with others, such as the lines of a card, the label of a field or the text of a notice. An app's screens that pass today can fail with this version where such a text is too faint.
- It leaves out what WCAG asks no contrast of: the text of a disabled control, an image such as a logotype, a text hidden from the screen reader, a text a dialog covers, and the values a wheel shows faded around the one it stands on.
- A failure names the text, the contrast it reads at, the two colours it was measured with and the contrast it needs.
- Nothing is removed.

## 0.43.1

- `expectFocusVisible` starts on the page shown on top when nothing holds the focus or a page it covers does, as after a page opened by its address; until now Tab sorted the covered page too, which is not laid out, and failed. A dialog on a page counts as the page shown.

## 0.43.0

The accessibility checks press Tab through every screen and fail a stop that shows no focus, and every control of the kit shows it (RUVIA Standard 18, WCAG 2.4.7).

- `expectFocusVisible(tester)` in `package:ruvia_kit/testing.dart` moves the focus with Tab through every stop and fails each that shows no `RuviaFocusRing`, no button edge in primary at 2 px and no field border of 2 px, naming it by its key, text and place. `expectAccessibleInEveryMode` runs it in the light theme, so an app's screens that pass today can fail with this version until their own controls show the focus.
- `themeData` rings every `TextButton`, `ElevatedButton` and `OutlinedButton` the keyboard focuses on its own edge, as it rings icon buttons; an outlined button keeps its edge in line strong, and in line while disabled.
- The need rows of `RuviaNeedChoice`, the rows of `RuviaStopPlaceChoice`, the stars of `RuviaStarChoice`, the segments of `RuviaSegmentedChoice` (and with them `RuviaThemeModeChoice` and the sign-in's way choice), the quick days of `RuviaDateField`, the legal links, the map's credits and the text of `RuviaLegalTextScreen` show the keyboard's focus with `RuviaFocusRing`; until now they showed a faint grey wash or nothing.
- `RuviaStopPlaceChoice` is one stop of Tab: the radio of the chosen stop place takes the focus, the arrow keys move the choice, and its row shows the ring. Until now each row and the chosen radio were stops of their own.
- Nothing is removed.

## 0.42.0

A keyboard user sees where the focus is on every control and reaches a page's content before its pinned action (RUVIA Standard 18, WCAG 2.4.3 and 2.4.7).

- `RuviaFocusRing`: the kit's keyboard focus, 2 px of primary 2 px off the control, while the keyboard moves the focus; `RuviaFocusRing.ofAncestor` follows the focus of the nearest `Focus` above it. `RuviaButton` draws its ring with it, as before.
- `themeData` rings every `IconButton` the keyboard focuses on its own edge, through `RuviaFocusRing.side(colors)`; an icon button whose style sets its own `side` passes it as `otherwise` to keep the ring. Until now an icon button showed only a faint grey circle.
- The shell's navigation rings the part the keyboard focuses: around the indicator at the bottom, so the part shown shows its focus too, and around the link on top.
- On a phone `RuviaPage` passes the keyboard's focus through all of its content, also what is scrolled below the pinned action, before the action; until now it went to the action halfway through.
- Nothing is removed.

## 0.41.1

- `focusableTapTargetGuideline` passes a bottom sheet's drag handle, which Material names like the modal barrier and Escape replaces, as it passes the barrier; the driver app's sheets keep their handle.

## 0.41.0

The apps check every screen as WCAG 2.1 AA asks, so a screen reader, a keyboard and text at 200 % reach everything (RUVIA Standard 18).

- `expectAccessibleInEveryMode(tester, (theme) => ...)` and `expectAccessible(tester)` in `package:ruvia_kit/testing.dart`: every tap target named and focusable, text at 4.5:1, in light and dark and with text at 200 %; `useLargeText(tester)` and `focusableTapTargetGuideline` on their own.
- The need rows of `RuviaNeedChoice`, the stars of `RuviaStarChoice` and the quick days of `RuviaDateField` take the keyboard's focus, and a screen reader hears each as one node with its state.
- `RuviaAnnouncementBanner`'s button takes the focus and names the notice it hides as its tooltip, „Hinweis „Neue Haltestelle“ ausblenden“, where it was „Hinweis ausblenden“.
- The sign-in steps hide their tap-to-close-the-keyboard area from a screen reader; `RuviaLogo` is an image to it.
- Sheets take their colour from `themeData`'s `bottomSheetTheme`, so a sheet open while the theme changes follows it.
- `lineStrong`, the edge of fields and secondary buttons, is a shade darker (#7C88A1 light, #707C9C dark), so it stands at 3:1 on every ground: `RuviaColors.lineStrong` and `Palette.lineStrongLight`/`lineStrongDark` changed.
- Nothing is removed.

## 0.40.0

A map can show 40 vehicles calmly and point at the few that need the control centre, so the portal's live map marks only what deviates (RUVIA Leitstand 4).

- `RuviaMapMarkerType.vehicleCalm`: a vehicle that runs as planned, a small dot in the muted ink with a thin ring, below every other vehicle; give it no label and the map writes none.
- `RuviaMapMarkerType.vehicleWarning` and `vehicleAlert`: a vehicle that deviates, in gold, or is in trouble, in the error colour, each a vehicle's dot on a halo of its colour, alerts on top.
- `RuviaStopDot` draws the three, so a legend shows what the map draws. A `switch` over `RuviaMapMarkerType` needs the three new cases.
- Nothing is removed.

## 0.39.0

A map can show a part of a service area that belongs to it at certain times only, so the portal shows a service's evening area beside its area (RUVIA Standard 16).

- `RuviaMapAreaType.timed`: a surface in gold with a dashed outline in ink. `RuviaAreaMap` cuts it out of the dimmed map like a regular area, so the map is clear inside both; a sketch's guide of this type shows muted like a regular one.
- Nothing is removed.

## 0.38.0

A stop place says whether passengers change to a bus or a train there, so the portal marks connection hubs and the passenger app lists them (RUVIA Standard 16).

- `StopPlace.connectionBufferMinutes`: the minutes to change there, 1 to 60, or null for a stop place that is no connection hub; `StopPlace.isConnectionHub` says whether it is one.
- `StopPlaceRepo.stopPlaceFragment` asks for `connectionBufferMinutes`, so it needs an API with connection hubs (ruvia-api#168).
- Nothing is removed.

## 0.37.0

A place names its town apart, so a list of rides can print the towns in bold or alone (RUVIA Leitstand 1).

- `RuviaPlace.town` and `RuviaPlace.withinTown`: the label's first part and the rest, as the API's `TripPlace` names them (`town`, `withinTown`); null where the API's type has none or an app did not ask for them. `fromMap` reads both, `copyWith` takes both.
- Nothing is removed.

## 0.36.0

A map can join a trip's pick-up and drop-off by its route, so it shows at a glance where a ride goes from and to (RUVIA Standard 23).

- `RuviaAreaMap.routes`: lines from a trip's start to its end, drawn above the areas and below their names, stops and markers, and framed with the rest. A road route is a solid line in the route colour (`RuviaColors.route`) on a band of the surface; a straight line is dotted. Arrowheads every 80 px along each point its way, in the route colour outlined in the surface's, so they show on the line and beside it in light and dark.
- `RuviaMapRoute` (`path`, `type`) and `RuviaMapRouteType` (`road`, `straight`). `RuviaMapRoute.ofTrip(pickUp:, dropOff:, lineString:)` reads the API's GeoJSON LineString, skipping positions that are no pair of numbers, and is the straight line from pick-up to drop-off when there is no line string or fewer than two positions in it.
- The arrowhead is a picture the map gets on each style it loads, `ruvia-route-arrow`, drawn in pure Dart with the `image` package, now a dependency of the kit. Its name is prefixed because OpenFreeMap's styles bring an image named `arrow` of their own.
- Nothing is removed.

## 0.35.0

The control centre's admins get their role's name, so the portal names an admin as „Administration der Leitstelle“ and no longer as „Andere Rolle“ (RUVIA Standard 15).

- `Role.admin` (`ADMIN`), between `platformAdmin` and `dispatcher` as the API sends them, named „Administration der Leitstelle“ / "Admin in the dispatch centre". An app that switches over every `Role` adds the case.
- Nothing is removed.

## 0.34.0

What failed with a sign-in step as a whole now shows right above its buttons, so a user who asked for too many codes sees why nothing happens next to the button they pressed (found in the browser check of the RUVIA demo on staging).

- `AuthStepLayout.alert`: a message in the error colours right above the buttons, also where a phone pins them to the bottom; a screen reader reads it out when it shows.
- `SignInErrorType.concernsField`: whether the message belongs under the field (an email, a code, a username or a password that is wrong) or above the buttons (too many codes, a locked username, an email not sent, no connection). `LoginScreen` and `OneTimePasswordScreen` show each where it belongs.
- Nothing is removed.

## 0.33.0

An answer to a session that has ended is dropped, so the next user on a shared device never sees the last one's data (found in the review of the passenger app's complaints, RUVIA Standard 13).

- `GraphqlService.performQuery` and `performMutation` throw `SessionExpiredError` when the request was sent with a session that ended before its answer came, by `endSession` or a refused refresh, whatever the answer: data or an API error. A request sent without a session keeps its answer. An app that maps `SessionExpiredError` to no message, as the RUVIA apps do, shows nothing for it.
- A refresh that answers after its session ended starts no session, so signing out during a refresh no longer signs the user in again on the next start, nor replaces the next user's session; one refused then ends none. A request refused with `UnauthenticatedError` after its session ended is not sent again with the next user's token.
- Nothing is removed.

## 0.32.0

Stars for the ratings of RUVIA Standard 13: the passenger app rates a ride with them and shows the rating given, the portal shows the ratings and their average.

- `RuviaStarChoice`: five stars to rate with, each a tap target of 52 with a star of 40. A tap hands on that many stars; the stars up to the one given fill, and „2 von 5 Sternen“ stands below once some are. A screen reader hears the five as a group of choices, each „n von 5 Sternen“ and whether it is the one chosen.
- `RuviaStars`: a rating of 0 to 5 stars to read, five stars of `size` (18 unless given), the first ones filled; a screen reader hears „4 von 5 Sternen“.
- `RuviaStar` and `StarPainter`: one star of the design, `filled` in the star colour, `empty` as a grey outline, or `outlined` in the star colour where it stands for stars, such as beside a count.
- `RuviaColors.star`, the colour of a star given: `#B87E00` in light, darker than gold so a star stands out 3:1 against the surface and the background, and gold in dark. In `design/tokens.json` as `star`.
- Nothing is removed.

## 0.31.0

A companion rides as a passenger, not as a need (Christian's choice for RUVIA Standard 11 on 2026-12-16): who travels with a companion counts them under „Wer fährt mit?“, where the passenger type „Begleitperson“ stays.

- `PassengerNeed.companion` and its name „Begleitperson“ are removed: `profileChoices` offers five needs, `rideChoices` four. `COMPANION` from an older API reads as `undefined`.
- Nothing is added.

## 0.30.0

What a passenger needs on their rides, for RUVIA Standard 11: the passenger app and the portal let them choose it, the driver app and the portal show it.

- `PassengerNeed`: `wheelchair`, `walkingAid`, `moreTimeToBoard`, `helpToBoard`, `assistanceDog`, `companion` and `undefined` for a need the app does not know yet, read with `fromString` and `listFromStrings` (null as none), named with `getName` (Rollstuhl, Rollator oder Gehhilfe, Mehr Zeit beim Ein- und Aussteigen, Hilfe beim Ein- und Aussteigen, Assistenzhund, Begleitperson, Andere Unterstützung), each with its `icon`. `profileChoices` are the six a profile offers, `rideChoices` the five of a ride, without the wheelchair, which a ride counts in its wheelchairs. `ofRide(needs, wheelchairs:)` is what a ride shows: the wheelchair first when it carries one, then its needs, each once.
- `RuviaNeedChoice`: the needs to choose from, each a row with a checkbox, its icon and its name, at least a tap target high; it hands on the needs chosen in the order of its choices. A screen reader hears each need's name and whether it is chosen.
- `RuviaNeedChips`: a ride's needs to read, as grey pills with their icons, the wheelchair first when the ride carries one; nothing when there are none.
- Nothing is removed.

## 0.29.0

The announcements of RUVIA Standard 10: the control centre writes them in the portal, and the passenger app shows them on top of booking and of the rides.

- `RuviaAnnouncementBanner`: an announcement as passengers see it. A restriction (`AnnouncementKind.disruption`) lies on gold with a warning sign, anything else on grey with an i; a screen reader hears the kind with the sign. Under the title and the text stand the names of the services it is about, when it names some, and until when it shows: „Rufbus Hagenow · bis 31.12., 23:59 Uhr“, or „Bis 16.12., 12:00 Uhr“. With `onDismiss` it has a button to hide it, „Hinweis ausblenden“, which a screen reader names after its notice, „Hinweis „Glätte“ ausblenden“; the portal's preview passes none.
- `AnnouncementKind`: `information`, `disruption` and `undefined` for a kind the app does not know yet, read with `fromString`, named with `getName` (Information, Einschränkung, Hinweis), and `choices`, the kinds a form offers.
- Nothing is removed.

## 0.28.0

Buttons for the driver app's help on a running tour (RUVIA Standard 9): reporting a fault beside raising an alarm, which has to stand out.

- `RuviaButton.emergency`: a call for help, filled in error-text with its label in on-primary, white on the dark red in the light theme and navy on the light red in the dark one.
- `RuviaButtonRow`: buttons side by side while each shows its label on one line there, sharing the room left over equally; otherwise one under the other, each across the width, so a label never wraps inside its button on a small phone or with large text. Each button is measured as it shows now; `spacing` is the gap, 8 unless given.
- Nothing is removed.

## 0.27.0

- `NoShiftRunningError`: the API refuses a message to every running shift while none runs, for the portal's „An alle schreiben“ of RUVIA Standard 9. Until now it came as an `UnhandledError`.
- Nothing is removed.

## 0.26.1

- In a browser, a click on a map's zoom buttons or on its (i) and the credit it opens no longer reaches the map below as well. On `RuviaAreaSketchMap` such a click set a point where the button sat. `RuviaMapZoomButtons` and `RuviaMapAttribution` sit on an element of their own (`pointer_interceptor`, Flutter's package for this), so the map gets only the clicks meant for it. In an app nothing changes: Flutter keeps the clicks from the map there already.

## 0.26.0

Names on the map's areas, for the fare zones of RUVIA Standard 7: a dispatcher sees which zone is which, and while drawing one, the zones beside it with their names and the zone it overlaps in error.

- `RuviaMapArea.label`: a short name `RuviaAreaMap` writes in the middle of the area, in ink on a halo of the surface, above the outlines; names that would overlap are left out until the map is zoomed in. `RuviaAreaSketchMap` writes its guides' labels muted.
- `RuviaAreaSketchMap` draws a guide of type `faulty` in error, filled and dashed, such as an area the sketch must not overlap; regular guides stay muted.
- `areaLabelsFeatureCollection(areas)` and `labelPosition(geometry)`: the label sits in the area's largest polygon, at the centroid of its outer ring where that lies on the polygon, else in the middle of the polygon's widest stretch along the centroid's line of latitude, such as for a zone that rings a town or a bent one; at the middle of the ring's box when it encloses nothing.
- Nothing is removed; an area without a label looks as before.

## 0.25.1

- `RuviaAreaMap` frames labelled markers with room for their longest label on the right, about 7 px a character, from the room of a plate such as LUP-RB 101 up to 160 px. A stop place's name at the right edge of the frame no longer runs off the map.

## 0.25.0

Stops for services that run from stop to stop (RUVIA Standard 6): the API now answers stop places near a place and trips that board and alight at them.

- `StopPlace`, `NearbyStopPlace` and `StopPlaceKind` (stop or virtual stop, named "Haltestelle" and "Virtuelle Haltestelle"); `StopPlaceRepo.nearbyStopPlaces(onDemandServiceId, latitude, longitude)` answers up to five stop places the shortest walk first, and `StopPlaceRepo.stopPlaceFragment` serves an app's own operations on stop places.
- `RuviaPlace` reads the API's `TripPlace`: `stopPlaceId`, `stopPlaceKind`, `walkMetres` and `walkSeconds`, all null at an address, and `atStopPlace`. `RuviaPlace.atStopPlace(nearby)` is the place at a nearby stop place. `toJson()` sends `stopPlaceId` when the place has one, as `TripPlaceInput` takes it, and nothing more, so a `LocationInput` stays as it was.
- `RuviaAreaMap` marks stop places with `RuviaMapMarkerType.stopPlace` (a disc in the new stop colour with an H) and `virtualStopPlace` (a smaller ring), below a trip's ends and its vehicle, with their names to the right where there is room: names that would overlap are left out until the map is zoomed in. `RuviaMapMarker.atStopPlace(stopPlace)` builds the marker.
- `RuviaStopPlaceSign`: the same sign as a widget, 22 wide by default; `RuviaStopDot` draws it for a stop place.
- `RuviaStopPlaceChoice`: the nearby stop places under a title, one radio row each with the sign, the name, and the kind with the walk ("Haltestelle · 280 m, 4 Min. zu Fuß"). It shows nothing without stop places.
- `RuviaWalk.text`, `distance` and `minutes`: a walk rounded to ten metres, to a tenth of a kilometre from one kilometre on, and to whole minutes rounded up.
- New colour tokens `stop` and `on-stop` in `design/tokens.json` and `RuviaColors`.
- Nothing is removed. An app with an exhaustive `switch` over `RuviaMapMarkerType` adds the two new types.

## 0.24.0

The service area stands out on every map: Christian asked for the area served to look like the map itself and the rest to be dimmed, the other way round from the tinted surface so far.

- `RuviaAreaMap` keeps a regular area as the map shows it, with its outline, and dims everything around it with the theme's scrim. Areas that overlap or touch are cut out as one; a hole of an area is dimmed again. A faulty area keeps its surface in error and cuts nothing out, and a map with no regular area dims nothing.
- `maskFeatureCollection(areas)`: the world minus the regular areas as a GeoJSON MultiPolygon, joined with the clipping of the `clipper2` package, a new dependency.
- `RuviaAreaSketchMap`, where an area is drawn, is unchanged: the area being drawn keeps its tinted surface.
- Nothing is removed; every map with areas takes the new look by moving the pin.

## 0.23.0

A spinner wherever a field waits for what it asked: Christian searched for a passenger in the portal and saw nothing move while the search ran.

- `RuviaField(loading: true)` shows a `RuviaFieldSpinner` at the end of the box, in place of `suffixIcon`, such as while a search runs.
- `RuviaFieldSpinner`: an inline spinner centred in the room a field keeps for an icon, named "Lädt …" for a screen reader.
- `RuviaAddressField` shows the spinner at the end of the box, before the map button, for as long as the search runs, also while the places it found before are still listed.
- Nothing is removed; a field without `loading` looks as before.

## 0.22.0

- `RuviaField(minLines:, maxLines:)`: a field of several lines, such as for the text of a legal text the portal publishes. It is `minLines` lines high at first, grows to `maxLines` and then scrolls; Enter starts a new line. Both default to 1, so every field so far stays one line.

## 0.21.0

The installation's legal texts in every app (RUVIA Standard 4): the imprint, the privacy notice, the conditions of carriage and the accessibility statement, which the API answers without a session.

- `LegalText` and `LegalTextKind`; `LegalTextRepo.legalTexts()` answers the current version of each kind published, and `LegalTextRepo.legalTextFragment` serves an app's own operations on legal texts.
- `LegalTextsCubit`, a core cubit the app provides once: `init()` loads the texts once, `refresh()` loads them again, `LegalTextsState.textOf(kind)` finds one.
- `RuviaLegalLinks`: the published texts as a row of links. A text published as a link opens its page; a text published as text calls `onOpenText`, where the app opens its route of `RuviaLegalTextScreen`.
- `RuviaLegalTextScreen`: one text by its kind, with its version and day, its paragraphs or a button to its page. It needs no session and loads the texts itself, so an app's route of it also opens from a link.
- `LoginScreen.footer` and `AuthStepLayout.footer`, below the buttons, for the legal links.
- `LegalTextsNotAcceptedError` and `LegalTextOutdatedError` by `extensions.errorCode`. `RuviaApiError` is sealed, so an app's exhaustive `switch` over it adds them.
- `RuviaPage` makes its title smaller when a word of it is wider than the line, so a long German compound such as "Beförderungsbedingungen" no longer breaks in the middle on a phone.

## 0.20.0

Times and days at a desk, as in FahrtenFinder's dashboard: Christian could no longer book a ride in the portal, since the wheels of 0.19.0 do not turn under a mouse dragging them in a browser. He asked for the time typed, as the dashboard takes it, and the day in the standard calendar dialog.

- `RuviaTimeField(typed: true)`: a text field for the time, with the clock and "--:--" while empty, and "Uhrzeit eingeben, z. B. 14:30" for a screen reader. The clock shows only where the widest time, the cursor and the hint fit beside it. It takes digits, a colon and a point, and calls `onChanged` with "HH:MM" as soon as what is typed names a time, else with the text. On losing the focus or on Enter it writes the time as "HH:MM". Label, help, error, `clearable` and `dense` look as in a field of wheels.
- `RuviaTimeField.parse` reads more: "9.30", an hour alone ("9" is 09:00) and the hour followed by the minutes ("930", "1430").
- `RuviaDateField(calendar: true)` opens Material's `showDatePicker` in place of the wheels, on the field's day, kept within `firstDate` and `lastDate`. `quickDays: true` adds buttons for today, tomorrow and the day after below the field ("Heute", "Morgen", "Übermorgen", each with its day), within the same days; a name too wide for its button, on the narrowest phones, shrinks rather than lose its end. `RuviaQuickDays` is that row on its own, for a form that puts the day beside another field and the buttons below both.
- `RuviaWheelSheet`'s wheels turn under a mouse dragging them, as under a finger.
- `pickRuviaTime` types into a typed field; `pickRuviaDate` types the day into the calendar's input and takes it with "OK".
- Nothing is removed. An app that does not pass the new options keeps its wheels; a time field of wheels now opens "930" at 09:30, which it read as no time before.

## 0.19.1

- `RuviaWheelSheet` opens on the app's root navigator, so it covers the whole app as a dialog does. A field in a page of a nested navigator, such as a tab of the passenger app, opened it above the navigation bar, which stayed tappable.

## 0.19.0

Times and days are picked on wheels, as in FahrtenFinder: Christian found that every time in the portal was free text.

- `RuviaTimeField` and `RuviaDateField`: a field that shows the time or day chosen, with a clock or a calendar, and opens `RuviaWheelSheet` on a tap, Enter or Space. The field writes into its `TextEditingController`, the time as "HH:MM" and the day as the language writes dates short ("4.1.2027"), and calls `onChanged`. An empty field shows the shape of what it takes, "--:--" or the language's "tt.mm.jjjj", and tells a screen reader "Uhrzeit wählen" or "Tag wählen". A box too narrow for the icon beside the whole text leaves the icon out. `clearable` adds a button that empties it, `dense` fits it into a row of a table, without label or line below. `RuviaTimeField.parse`/`format` and `RuviaDateField.parse`/`format` read and write what the fields hold.
- `RuviaWheelSheet.showTime` and `showDate`: a bottom sheet with the hours and minutes, or the day, month and year with the weekday, and "Übernehmen" below. Minutes move in steps of five; a time already off the step opens in steps of one. The sheet is as wide as the content at most and follows light and dark.
- `package:ruvia_kit/testing.dart` gets `pickRuviaTime`, `pickRuviaDate` and `clearRuviaField`, which pick on the wheels as a user does. The kit now depends on `flutter_test` for them.
- Nothing is removed or changed: an app on 0.18.0 keeps working.

## 0.18.0

The map's credit in the browser: Christian asked whether "OpenFreeMap © OpenMapTiles Data from OpenStreetMap" could go, and in the dark theme it was a white bar on the navy map. It must stay, as OpenStreetMap and OpenMapTiles require it, but OpenStreetMap's attribution guidelines let an interactive map fold it behind an (i).

- `RuviaAreaMap` and `RuviaAreaSketchMap` show their own credit in a browser instead of MapLibre's: an (i) in the bottom right that opens "OpenFreeMap © OpenMapTiles Data from OpenStreetMap", each name a link to its page, and folds it away again. It starts folded and takes the theme's colours. In an app MapLibre's own (i) stays.
- The kit depends on `url_launcher` for the links.
- Nothing is removed. An app on 0.17.0 keeps working; one on 0.16.0 or older adds 0.17.0's errors to an exhaustive `switch` over `RuviaApiError`.

## 0.17.0

The control centre gives a ride to another shift by hand: the API refuses a shift that cannot take the ride, one with no room, and one where the ride fits only later without a reason.

- `ShiftNotAssignableError`, `NoRoomInShiftError` and `RideLateError` by `extensions.errorCode`. `RideLateError.delayMinutes` says how many minutes later the ride fits, from `extensions.fields.delayMinutes`.
- `RuviaApiError` is sealed, so an app's exhaustive `switch` over it adds the new errors; an app that switches with a default case keeps working.

## 0.16.0

Light, dark or the system's: Christian asked how to get the light theme, and the apps had no way but the device's own setting.

- `ThemeModeStore` keeps the theme chosen on the device (`shared_preferences`, key `ruvia_theme_mode`). `ThemeModeStore.open()` loads it before `runApp`, so `read()` answers at once; where the device keeps nothing it follows the system.
- `ThemeModeCubit` with `ThemeModeState.themeMode`, `ThemeMode.system` until `init()` takes the choice kept. `select` shows the new theme at once and keeps it. The choice belongs to the device and outlasts a sign-out.
- `RuviaThemeModeChoice`: Hell, Dunkel and System on a `RuviaSegmentedChoice`, with a line on what System means. The app puts its heading above it, `RuviaKitLocalizations.themeModeTitle` ("Darstellung").
- An app provides the cubit as `ThemeModeCubit(themeModeStore: store)..init()` and builds its `MaterialApp` with `themeMode: themeModeState.themeMode`, as `example/` does. `RuviaAreaMap` and `RuviaAreaSketchMap` already follow the app's theme, so the map turns with it.
- Nothing is removed or changed: an app on 0.15.0 keeps working and follows the system as before.

## 0.15.0

The control centre changes a booked ride: the API refuses a change once the ride is cancelled or its passengers are on board, and the portal says so in the API's words.

- `BookingNotChangeableError`, by `extensions.errorCode` `BookingNotChangeableError`. `RuviaApiError` is sealed, so an app's exhaustive `switch` over it adds the new error; an app that switches with a default case keeps working.

## 0.14.0

The map that picks a place shows where the Rufbus runs: Christian saw only Germany in the passenger app and could not tell where trips are allowed.

- `RuviaPlacePicker(areas: ...)` and `RuviaPlacePicker.show(areas: ...)` draw areas, such as where the app's services run, and the hint above the address then says that trips start and end in the areas marked. Without a start the map frames the areas instead of showing Germany; with a start it stays at the start and draws the areas around it.
- `RuviaAddressField.mapAreas` hands the areas to its map.
- `RuviaAreaMap.framesShapes`: false keeps the map at its `center` and draws the shapes without moving to them. It defaults to true, as before.
- Nothing is removed or changed: an app on 0.13.0 keeps working.

## 0.13.0

Drawing the service area on the map: in Christian's test nobody had a GeoJSON file at hand, so the control centre draws the area point by point.

- `RuviaAreaSketch`, an area drawn point by point: closed surfaces (`RuviaSketchPart`) and at most one line being drawn, with `addPoint`, `close`, `removeLastPoint`, `movePoint`, `insertPoint`, `removePoint`, `removePart`, `toGeometry()` as a GeoJSON MultiPolygon and `fromGeometry` to change an area again. `RuviaSketchVertex` names a point.
- `RuviaAreaSketchMap` shows a sketch with a handle on each point and in the middle of each side, and reports clicks on the map, clicks on a point, a point dragged and the middle of a side clicked or dragged. It shows `guides` dashed under the sketch, `problems` as rings in error, a dashed line from the line being drawn to the mouse, and flies to `focus`.
- `RuviaAddressField.mapTitle` is optional: without it the field has no map button, for a field over a map already.
- Nothing is removed or changed: an app on 0.12.0 keeps working.

## 0.12.0

Drivers without an email sign in: many drivers, often retired, have no email address, so the control centre gives them a username and a password.

- `LoginScreen(onSignedInWithPassword: ...)` offers "With email" and "With username". With the username it asks for the username and the password, with a button that shows the password, signs in at once, loads the viewer, marks the app signed in and calls `onSignedInWithPassword`. Without the callback the screen stays as it was.
- `LoginCubit.signInWithPassword` and `LoginCubit.updateUsesPassword`; `LoginState.usesPassword`. `AuthRepo.signInWithPassword` calls the driver API's `signInWithPassword`.
- `InvalidCredentialsError` for a wrong username or password, `SignInErrorType.invalidCredentials`, and `SignInErrorType.passwordLocked`, which says how long a username locked by wrong passwords waits, from `retryAfter`: in minutes up to an hour, in hours beyond.
- `User.username`, which `ViewerRepo.me` now asks for. **Breaking:** `User.email` is nullable, as a driver who signs in with a password may have none; an app that reads `email` as a `String` handles null.
- `RuviaSegmentedChoice` and `RuviaSegmentedChoiceOption`, the choice on a track the portal and the passenger app each kept a copy of. `RuviaField.obscureText` and `RuviaField.suffixIcon`.

## 0.11.2

Maps that read: in Christian's test the dark map looked empty, its street names dark grey on black, and its names were English („Germany“, „Cologne“).

- `RuviaAreaMap` draws OpenFreeMap's Fiord in the dark theme in place of Dark: navy like the apps, with names that read on it. `RuviaAreaMap.darkStyle` names it. The light theme keeps Positron.
- The map writes the names of places, streets and waters in the app's language where the map data has them („Deutschland“, „Köln“), in both themes, and falls back to the local name.
- Nothing is removed or changed: an app on 0.11.1 keeps working.

## 0.11.1

The address under the pin shows again: in Christian's test on staging, „Abholort auf der Karte“ kept saying „Adresse wird gesucht …“ and „Diesen Ort nehmen“ stayed off.

- `RuviaPlacePicker` leaves room for two lines of the address under the map, and cuts a longer one with an ellipsis, so the map keeps its size whether it looks, finds or finds nothing. A two-line address used to shrink the map; in the browser a map that changes its size comes to rest again, and each rest started a new lookup, which changed the text and the size again.
- `PlacePickerCubit.lookUp` looks up the point of its last lookup only once, so a map that comes to rest on the same point again starts no new lookup. Zooming out and back in looks it up again.
- „Adresse wird gesucht …“ wraps on a narrow screen instead of running off it.
- Nothing is removed or changed: an app on 0.11.0 keeps working.

## 0.11.0

The apps feel like web pages in the browser: Christian's first test on staging found the phone's animations there on every click.

- In the browser, `themeData` and `darkThemeData` show no ripple where the user clicks, and a new page shows at once in place of sliding or zooming in. Hover and the pressed state stay. On a phone nothing changes.
- `ruviaThemeData({brightness, web})` builds the theme for either place; `web` is true when the app runs in a browser.
- Nothing is removed or changed: an app on 0.10.0 keeps working.

## 0.10.0

The control centre's live map, RUVIA Leitstelle 1: every vehicle on the road with its plate, on a map that keeps its view while the vehicles move.

- `RuviaMapMarker.label` is a short text the map writes to the right of a marker, in ink on a halo of the surface colour (Noto Sans Bold, 13 px, from the style's own glyphs), such as a vehicle's plate. Labels never hide each other, and the frame leaves room for them on the right.
- `RuviaAreaMap.frameKey`: with a key, the map frames its shapes the first time it has any and again only when the key changes, so markers that move with every poll keep the view the user chose. Without one it frames whenever the shapes change, as before.
- Nothing is removed or changed: an app on 0.9.0 keeps working.

## 0.9.0

The vehicle on the map, for the passenger's live status of RUVIA Rufbus 6.

- `RuviaMapMarkerType.vehicle` marks where a ride's vehicle is on a `RuviaAreaMap`: a dot in gold with an ink centre, larger than a stop (`RuviaSize.vehicle`, 18 px) and drawn above the stops. The map frames it with the other markers, and again whenever it moves.
- `RuviaVehicleDot` is the same dot beside a ride's live status; `RuviaStopDot` draws it for the vehicle's type.
- New design token `size-vehicle`.
- Breaking for an app that switches over every `RuviaMapMarkerType`: such a `switch` must name `vehicle`, or end in a wildcard. Nothing else an app uses changed.

## 0.8.0

The frame of a signed-in app, RUVIA Rufbus 4: the driver app is built from it, and the passenger app, which had its own copy, can move to it.

- `RuviaAppShell` holds an app's parts and the navigation between them: a bar at the bottom on a phone, a bar on top with the logo in a window of 600 px or wider. It takes the parts as `RuviaShellItem`s (name, icon, label), the index of the one shown and the page itself, and tells the app which part was chosen (`onSelected`), so it works with any router.
- `RuviaPage` is a page inside the shell: title, intro, sections and one main action. On a phone the action is pinned to the bottom; in a wider window it follows the sections, in a column of at most 480 px.
- `RuviaCard` is a section of a page on the surface colour, as high as its children.
- `RuviaStopDot` draws a stop of a trip as `RuviaAreaMap` marks it: green where passengers board, ink with a light centre where they alight.
- New copy: `shellNavigation`, what a screen reader calls the navigation in the bar on top.
- Nothing is removed or changed: an app on 0.7.0 keeps working.

## 0.7.0

The address field and the trip markers of the passenger app, RUVIA Rufbus 3; the portal reuses them later.

- `RuviaAddressField` finds a place as the user types its address, or on a map. It asks the app's `RuviaAddressSearch` (`addressSuggestions(text)`, `addressAt(latitude, longitude)`), which the app implements with its own repo, so the kit knows no operation of the app's API. A place is a `RuviaPlace` (label, latitude, longitude), the shape of the API's `Location`.
- `RuviaPlacePicker` is a full-screen map with a pin in its centre; `RuviaPlacePicker.show(context, ...)` returns the address the API finds under the pin, or null.
- `AddressSearchCubit` and `PlacePickerCubit` drive the two; `AddressSearchErrorType` names why a lookup found nothing.
- `RuviaAreaMap` marks a trip's pick-up and drop-off (`markers`, a `RuviaMapMarker` of `RuviaMapMarkerType.pickUp` or `dropOff`), frames a single place at street level, starts at a `center` when it has nothing to frame, reports where it rests (`onCenterIdle`) and, with `fillsScreen`, zooms with the wheel on the web and has square corners.
- New typed errors: `OutsideAreaError`, `ServiceUnavailableError`, `NoOfferError`, `ProfileIncompleteError` and `BookingNotCancellableError`, each with the API's message. Before, they came as `UnhandledError`.
- Breaking for an app that switches over every `RuviaApiError`, which is sealed: such a `switch` must name the five new classes, or end in a wildcard. Nothing else an app uses changed.

## 0.6.0

The app shell every RUVIA app starts from, for the driver and passenger apps of RUVIA Fundament 7.

- `RuviaFlavor` (`local`, `stg`, `prod`) names a build; `RuviaFlavor.fromParameter` refuses a name it does not know.
- `RuviaAudience` (`portal`, `driver`, `passenger`) names the API an app talks to.
- `RuviaApiEnvironment.fromParameter(flavor, audience: ...)` gives the API's address: local `http://localhost:4000/api/<audience>`, staging `https://ruvia-api-stg.fly.dev/api/<audience>`, production only from `--dart-define=RUVIA_API_URL`, which overrides every flavor. It takes the place of each app's own `ApiEnvironment`.
- `startRuviaApp(environment)` runs the startup in one order: the address (a production build without one stops), `RuviaConstants.apiBaseUrl`, path URLs on the web, the Flutter binding, and the app's one `GraphqlService`.
- `emailBreakingOnlyBeforeAt(email)` lets an email in a text wrap only before its "@", never after a hyphen inside it. The code step of sign-in uses it, and `AuthStepLayout` takes an `introSemanticsLabel` so a screen reader reads the address as typed.
- Nothing is removed: an app on 0.5.0 keeps working. One that moves to `startRuviaApp` drops its own `usePathUrlStrategy` call.

## 0.5.0

Breaking: a RUVIA installation serves one customer with one transport operator, so the kit knows no tenant, organisation or membership any more. It needs the API of RUVIA Fundament 11, whose `me` answers with `roles`.

- `User` has `roles`, a list of `Role`, in place of `platformRole` and `memberships`. It is empty for a passenger. `ViewerRepo.me` reads `id`, `email`, `name` and `roles`.
- `Role` is `platformAdmin`, `dispatcher` or `driver`; `operatorAdmin` is gone. `getName(context)` names the dispatcher together with the dispatch centre, as the portal shows the role.
- `PlatformRole`, `OrganisationKind`, `Membership`, `Organisation` and `Tenant` are removed, with their names in the kit's copy.
- An app that showed `viewer.platformRole` or `viewer.memberships` shows `viewer.roles`; one that took a tenant's id from a membership sends none, as the API finds the installation's tenant itself.

## 0.4.2

- `RuviaAreaMap` frames its areas and points 64 px above its lower edge. On the web, on a map as narrow as a phone, the attribution wraps to two lines and still hid an area's lower edge.

## 0.4.1

- `RuviaAreaMap` frames its areas and points above the map data's attribution, which on the web is a bar along the bottom and hid an area's lower edge.
- On the web the mouse wheel scrolls the page around `RuviaAreaMap` instead of zooming the map as well; the zoom buttons and a double click zoom. Apps keep pinch and wheel zoom.

## 0.4.0

- `RuviaAreaMap`: a map of OpenFreeMap through MapLibre (`maplibre_gl`), Positron in the light theme and Dark in the dark one, that draws service areas (`RuviaMapArea`, regular or faulty) as outlined surfaces and places (`RuviaMapPoint`) as rings, frames them, and has zoom buttons and the map data's attribution. Outlines come from the rings, so a polygon that crosses itself still shows.
- `package:ruvia_kit/testing.dart` with `useMapPlaceholder()`, for widget tests of screens with a map.
- Apps on iOS need iOS 15.5, the minimum of MapLibre Native. On the web the map loads maplibre-gl-js from unpkg.com.

## 0.3.0

- `ViewerRepo.me` also loads the user's platform role and memberships: `User` has `platformRole` (`PlatformRole`, empty for most users) and `memberships`, each with its `Role`, `Organisation` (name and `OrganisationKind`) and `Tenant`. The enums name themselves through `getName(context)`, in English and German. Apps that build a `User` themselves keep working: both fields are optional.

## 0.2.0

Breaking: the kit follows the apps' Flutter conventions, with fahrtenfinder_dashboard as the template.

- `GraphqlService()` takes no endpoint: it sends to `RuviaConstants.apiBaseUrl`, which the app sets in `mainCommon`. Queries and mutations take an `operationName`.
- `SignInRepo` is split into `AuthRepo` (`requestSignInCode`, `signIn`, `signOut`) and `ViewerRepo` (`me`).
- `SignInCubit` is replaced by the core cubit `ViewerCubit` and the screen cubits `LoginCubit` and `OneTimePasswordCubit`, which take the app's `MainCubit` through the interface `RuviaMainCubit`. Restoring the session, signing out and an ended session move to the app's `MainCubit`.
- `SignInScreen` is split into `LoginScreen` and `OneTimePasswordScreen`, two routes of the app; they navigate through the callbacks `onCodeSent`, `onSignedIn` and `onChangeEmail`.
- `OneTimePasswordCubit` clears its state once signed in, so a route guard on `codeExpiresAt` keeps the used code step closed.
- `RuviaTheme.light` and `.dark` are now `themeData` and `darkThemeData`.
- The example app is built like an app: flavors, `mainCommon`, `Constants`, `MainCubit`, go_router, a global `BlocObserver` and its own copy in English and German.

## 0.1.0

- Design system from the approved RUVIA design: light and dark themes, colour and text-style theme extensions, spacing, radius and size constants, Poppins in four weights, and the `Spinner`, `RuviaButton`, `RuviaField` and `RuviaLogo` components.
- `GraphqlService`: access token on every request, refresh before expiry and after `UnauthenticatedError`, typed errors for every API error code.
- Sign-in by email code: `SignInRepo`, `SignInCubit` and `SignInScreen`, with the session in secure storage.
- Copy in English and German.
