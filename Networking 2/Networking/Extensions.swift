//
//  Extensions.swift
//  Networking
//
//

import Foundation
import UIKit

extension UIImageView {
  func loadImage(url: URL) -> URLSessionDownloadTask {
    let session = URLSession.shared
    let downloadTask = session.downloadTask(with: url) { [weak self] url, _, error in
      if error == nil, let url = url, let data = try? Data(contentsOf: url), let image = UIImage(data: data){
        DispatchQueue.main.async {
            if let weakSelf = self {
                weakSelf.image = image
            }
        }
      }
    }
    downloadTask.resume()
    return downloadTask
  }
}

extension UIViewController {
  func showLoadError(retry: @escaping () -> Void) {
    let alert = UIAlertController(title: "Couldn't load Digimon", message: "Check your internet connection and try again.", preferredStyle: .alert)
    alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
    alert.addAction(UIAlertAction(title: "Try Again", style: .default) { _ in retry() })
    present(alert, animated: true)
  }
}
