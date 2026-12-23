# Digimon App

An iPhone app for browsing Digimon. Pick one from the list to see its picture, its level and a description you can read in English or Japanese.

## What it does

- Lists 100 Digimon from the [Digimon API](https://digi-api.com)
- Shows a picture, level and description for each one
- Switches the description between English and Japanese when both are available
- Shows a message with a Try Again button if loading fails

## Built with

- Swift and UIKit, with a storyboard for the screens
- `URLSession` to download the data and pictures
- `Codable` to turn the API's JSON into Swift types

## Run it

You need a Mac with Xcode. The app runs on iOS 15.5 or later, and there is no API key to set up.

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
| `DigiListVC.swift` | The list of Digimon |
| `DigimonDetailVC.swift` | The page for one Digimon |
| `File.swift` | The types that match the API's data |
| `Extensions.swift` | Picture loading and the error message |
| `Base.lproj/Main.storyboard` | The layout of both screens |

## Credits

Digimon data and pictures come from [digi-api.com](https://digi-api.com). This is a fan project made for learning and isn't connected to the owners of Digimon.
