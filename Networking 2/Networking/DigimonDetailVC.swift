//
//  ViewController.swift
//  Networking
//
//  
//

import UIKit

class DigimonDetailVC: UIViewController {
    
    @IBOutlet weak var digiName: UILabel!
    @IBOutlet weak var digiImage: UIImageView!
    @IBOutlet weak var digiLevel: UILabel!
    @IBOutlet weak var digiDescription: UILabel!
    @IBOutlet weak var translateButton: UIButton!
    
    var id: Int = 0
    var downloadTask: URLSessionDownloadTask?
    
    //the API sends the description in English and Japanese for many Digimon
    var englishText: String?
    var japaneseText: String?
    var showingEnglish = true
    
    override func viewDidLoad() {
        super.viewDidLoad()
        //hide the placeholder text until the real details arrive
        digiName.text = "Loading..."
        digiLevel.text = nil
        digiDescription.text = nil
        translateButton.isHidden = true
        loadDigimon()
    }
    
    func loadDigimon() {
        let url = URL(string: "https://digi-api.com/api/v1/digimon/\(id)")!
        let dataTask = URLSession.shared.dataTask(with: url) { [weak self] data, _, error in
            if let error = error {
                print("Failure: \(error.localizedDescription)")
            }
            let digimon = data.flatMap { self?.parse(data: $0) }
            //the UI can only be updated on the main thread
            DispatchQueue.main.async {
                guard let self = self else { return }
                if let digimon = digimon {
                    self.updateUI(digimon: digimon)
                } else {
                    self.digiName.text = nil
                    self.showLoadError { [weak self] in self?.loadDigimon() }
                }
            }
        }
        dataTask.resume()
    }
    
    func parse(data: Data) -> Digimon? {
        do {
            return try JSONDecoder().decode(Digimon.self, from: data)
        } catch {
            print("JSON error: \(error)")
            return nil
        }
    }
    
    func updateUI(digimon: Digimon) {
        digiName.text = digimon.name
        //.first is nil when the list is empty, where [0] would crash
        digiLevel.text = digimon.levels?.first?.level ?? "Unknown level"
        
        englishText = description(in: "en", from: digimon)
        japaneseText = description(in: "ja", from: digimon)
        showingEnglish = englishText != nil
        showDescription()
        
        if let href = digimon.images?.first?.href, let url = URL(string: href) {
            downloadTask = digiImage.loadImage(url: url)
        }
    }
    
    //matches on the start of the code, because the API writes "en_us" and "jap"
    //some descriptions are empty text, which counts as not having one
    func description(in language: String, from digimon: Digimon) -> String? {
        let match = digimon.descriptions?.first { $0.language?.lowercased().hasPrefix(language) == true }
        guard let text = match?.description, !text.isEmpty else { return nil }
        return text
    }
    
    func showDescription() {
        let text = showingEnglish ? englishText : japaneseText
        digiDescription.text = text ?? "No description available."
        //only offer to switch when there are two languages to switch between
        translateButton.isHidden = englishText == nil || japaneseText == nil
        translateButton.configuration?.title = showingEnglish ? "Show Japanese" : "Show English"
    }
    
    @IBAction func translateButtonTapped(_ sender: Any) {
        showingEnglish.toggle()
        showDescription()
    }
}
