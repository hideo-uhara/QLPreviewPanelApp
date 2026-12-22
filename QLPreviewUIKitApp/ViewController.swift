//
// ViewController.swift
//

import QuickLook
import UIKit

class FileItem {
	let url: URL
	var thumbnail: UIImage! = nil
	
	init(url: URL) {
		self.url = url
	}
}

class FileTableViewCell: UITableViewCell {
	var fileItem: FileItem! = nil
	var thumbnailTask: Task<Void, Never>! = nil
	
	override func prepareForReuse() {
		super.prepareForReuse()
		
		self.fileItem = nil
		if self.thumbnailTask != nil {
			self.thumbnailTask.cancel() // 以前のタスクはキャンセル
			self.thumbnailTask = nil
		}
		
		let activityIndicatorView: UIActivityIndicatorView = self.viewWithTag(1) as! UIActivityIndicatorView
		let imageView: UIImageView = self.viewWithTag(2) as! UIImageView
		let fileNameLabel: UILabel = self.viewWithTag(3) as! UILabel
		
		activityIndicatorView.stopAnimating()
		imageView.image = nil
		fileNameLabel.text = ""
	}
}

class ViewController: UIViewController {
	let fileURLList: [URL] = [
		Bundle.main.url(forResource: "IMG_3802", withExtension: "jpeg")!,
		Bundle.main.url(forResource: "IMG_3809", withExtension: "jpeg")!,
		Bundle.main.url(forResource: "IMG_3813", withExtension: "jpeg")!,
		Bundle.main.url(forResource: "IMG_1948", withExtension: "jpeg")!,
	]
	let thumbnailGenerator: ThumbnailGenerator = ThumbnailGenerator()
	
	var fileItems: [FileItem] = []
	
	@IBOutlet var tableView: UITableView!
	
	override func viewDidLoad() {
		super.viewDidLoad()
		
		let navigationBarAppearance: UINavigationBarAppearance = UINavigationBarAppearance()
		
		navigationBarAppearance.configureWithTransparentBackground()
		//navigationBarAppearance.configureWithOpaqueBackground()

		self.navigationController?.navigationBar.standardAppearance = navigationBarAppearance
		self.navigationController?.navigationBar.scrollEdgeAppearance = navigationBarAppearance
		self.navigationController?.navigationBar.compactAppearance = navigationBarAppearance
		
		for url: URL in self.fileURLList {
			self.fileItems.append(FileItem(url: url))
		}
		
		self.tableView.reloadData()
	}
	
}

extension ViewController: UITableViewDataSource {

	func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
		return self.fileItems.count
	}
	
	func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
		let fileItem: FileItem = self.fileItems[indexPath.row]
		let fileTableViewCell: FileTableViewCell = tableView.dequeueReusableCell(withIdentifier: "FileTableViewCell", for: indexPath) as! FileTableViewCell
		let activityIndicatorView: UIActivityIndicatorView = fileTableViewCell.viewWithTag(1) as! UIActivityIndicatorView
		let imageView: UIImageView = fileTableViewCell.viewWithTag(2) as! UIImageView
		let fileNameLabel: UILabel = fileTableViewCell.viewWithTag(3) as! UILabel
		
		fileTableViewCell.fileItem = fileItem
		
		imageView.image = fileItem.thumbnail
		fileNameLabel.text = FileManager.default.displayName(atPath: fileItem.url.fullPath())
		
		if fileItem.thumbnail == nil {
			activityIndicatorView.startAnimating()
			
			fileTableViewCell.thumbnailTask  = Task(priority: .utility) {
				defer {
					fileTableViewCell.thumbnailTask = nil
				}
				
				do {
					let scale: CGFloat = self.view?.window?.windowScene?.screen.scale ?? UIScreen.main.scale
					
					fileItem.thumbnail = try await self.thumbnailGenerator.thumbnail(url: fileItem.url, size: imageView.frame.size, scale: scale) ?? UIImage(named: "PhotoSlash")!
					
					// imageは非同期で作成されるので、作成された時点でcellのfileItemが同じかチェック
					if fileTableViewCell.fileItem === fileItem {
						imageView.image = fileItem.thumbnail
						activityIndicatorView.stopAnimating()
					} else {
						// 違う場合は、cellは再利用されている(prepareForReuseが呼ばれている)
					}
				} catch {
					#if DEBUG
					print(error.localizedDescription)
					#endif
				}
			}
		}
		
		return fileTableViewCell
	}
}

extension ViewController: UITableViewDelegate {
	
	func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
		return 72.0
	}
	
	func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
		if let indexPathForSelectedRow: IndexPath = self.tableView.indexPathForSelectedRow {
			let fileUrl: URL = self.fileItems[indexPathForSelectedRow.row].url
			
			#if DEBUG
			print(fileUrl)
			#endif
			
			if FileManager.default.fileExists(atPath: fileUrl.fullPath()) {
				if QLPreviewController.canPreview(NSURL(fileURLWithPath: fileUrl.fullPath())) {
					let previewController: QLPreviewController = QLPreviewController()
					
					previewController.dataSource = self
					previewController.delegate = self
					
					/*
					 if #available(iOS 26.0, *) {
						previewController.preferredTransition = .zoom { context in
							return tableView.cellForRow(at: indexPath)
						}
					 }
					 */
					
					self.present(previewController, animated: true)
				} else {
					#if DEBUG
					NSLog("Can't Preview.[%@]", fileUrl.fullPath())
					#endif
				}
			}
		}
	}
}

extension ViewController: QLPreviewControllerDataSource {
	
	func numberOfPreviewItems(in controller: QLPreviewController) -> Int {
		return 1
	}
	
	func previewController(_ controller: QLPreviewController, previewItemAt index: Int) -> QLPreviewItem {
		var nsUrl: NSURL = NSURL(fileURLWithPath: "dummy") // ダミー
		
		if let indexPathForSelectedRow: IndexPath = self.tableView.indexPathForSelectedRow {
			let fileUrl: URL = self.fileItems[indexPathForSelectedRow.row].url
			
			nsUrl = NSURL(fileURLWithPath: fileUrl.fullPath())
		}
		
		return nsUrl
	}
}

extension ViewController: QLPreviewControllerDelegate {
	
	func previewController(_ controller: QLPreviewController, frameFor item: any QLPreviewItem, inSourceView view: AutoreleasingUnsafeMutablePointer<UIView?>) -> CGRect {
		var rect: CGRect = .zero
		
		if let indexPathForSelectedRow: IndexPath = self.tableView.indexPathForSelectedRow {
			let fileTableViewCell: FileTableViewCell = self.tableView.cellForRow(at: indexPathForSelectedRow) as! FileTableViewCell
			let imageView: UIImageView = fileTableViewCell.viewWithTag(2) as! UIImageView
			let imageWith: CGFloat = imageView.frame.size.width
			var imageSize: CGSize = CGSize(width: imageWith, height: imageWith)
			
			if self.fileItems[indexPathForSelectedRow.row].thumbnail != nil {
				imageSize = self.fileItems[indexPathForSelectedRow.row].thumbnail.size
				
				// 表示されている位置を計算
				let imageFrame: CGRect = imageView.frame.aspectFitFrame(size: imageSize)
				
				view.pointee = self.tableView
				rect = self.tableView.convert(imageFrame, from: fileTableViewCell)
			}
		}
		
		return rect
	}
	
	func previewController(_ controller: QLPreviewController, transitionImageFor item: any QLPreviewItem, contentRect: UnsafeMutablePointer<CGRect>) -> UIImage? {
		
		var image: UIImage! = nil
		
		if let indexPathForSelectedRow: IndexPath = self.tableView.indexPathForSelectedRow {
			image = self.fileItems[indexPathForSelectedRow.row].thumbnail
			
			if image != nil {
				contentRect.pointee = CGRect(origin: CGPoint(x: 0.0, y: 0.0), size: image.size)
			}
		}
		
		return image
	}
	
	func previewController(_ controller: QLPreviewController, editingModeFor previewItem: any QLPreviewItem) -> QLPreviewItemEditingMode {
		return .disabled // 編集不可
	}
	
}

