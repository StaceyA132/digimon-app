# Digimon App

An iPhone app for exploring Digimon, styled like a Digivice. Browse all 1,488 of them, search by name and follow how each one evolves.

| Opening | Home | Details | Evolutions | Dark mode |
| --- | --- | --- | --- | --- |
| ![Digivice with a pixel egg](docs/screenshots/opening.png) | ![Partner of the day and the grid](docs/screenshots/list.png) | ![Page for one Digimon](docs/screenshots/detail.png) | ![Evolutions](docs/screenshots/evolutions.png) | ![Dark mode](docs/screenshots/dark.png) |

## What it does

- Loads every Digimon in the [Digimon API](https://digi-api.com), a page at a time as you scroll
- Opens on a Digivice with an egg about to hatch
- Picks a different partner of the day every day
- Searches by the start of a name and filters by level
- Colors each page by the Digimon's attribute: blue, green, purple or orange
- Shows each Digimon's picture, level, type, attribute and skills
- Shows what it evolves from and to, and opens any of them with a tap
- Plays a full-screen evolution: the Digimon spins into white light and comes out as the next one
- Makes the picture breathe, bounce when you tap it and tilt when you drag it or move the phone
- Switches the description between English and Japanese when both are available
- Has a light and a dark theme
- Shows a message with a Try Again button if loading fails

## Built with

- Swift and SwiftUI
- `async`/`await` with `URLSession` to download the data
- Core Motion to tilt the picture with the phone
- `Codable` to turn the API's JSON into Swift types

## Run it

You need a Mac with Xcode. The app runs on iOS 17 or later, and there is no API key to set up.

1. Clone the project:

   ```
   git clone https://github.com/StaceyA132/digimon-app.git
   ```

2. Open `Networking 2/Networking.xcodeproj` in Xcode.
3. Choose an iPhone simulator and press Run.

## Where things are

Everything is in `Networking 2/Networking`:

| File | What it does |
| --- | --- |
| `DigimonApp.swift` | Starts the app |
| `DigimonListView.swift` | The grid of Digimon and the search |
| `DigimonDetailView.swift` | The page for one Digimon |
| `OpeningView.swift` | The opening screen and the pixel egg |
| `EvolutionScene.swift` | The full-screen evolution |
| `DigimonStage.swift` | The big picture that breathes, bounces and tilts |
| `DigimonPicture.swift` | Downloads a picture and clears its white background |
| `Tilt.swift` | Reads how the phone is being tilted |
| `DigimonStore.swift` | Keeps the list and loads more as you scroll |
| `DigimonAPI.swift` | Talks to the Digimon API |
| `File.swift` | The types that match the API's data |
| `Theme.swift` | The Digivice colors, fonts and screen |

## Credits

Digimon data and pictures come from [digi-api.com](https://digi-api.com). The fonts are [Dela Gothic One](https://fonts.google.com/specimen/Dela+Gothic+One) and [DotGothic16](https://fonts.google.com/specimen/DotGothic16), used under the SIL Open Font License. This is a fan project made for learning and isn't connected to the owners of Digimon.
