//
// Extensions.swift
//

import UIKit

nonisolated extension URL {
	
	init(withPath: String) {
		if #available(iOS 16.0, *) {
			self.init(filePath: withPath)
		} else {
			self.init(fileURLWithPath: withPath)
		}
	}
	
	func fullPath() -> String {
		if #available(iOS 16.0, *) {
			return self.path(percentEncoded: false)
		} else {
			return self.path
		}
	}
	
}

nonisolated extension CGRect {
	
	func aspectFitFrame(size: CGSize) -> CGRect {
		let xRatio: Double = self.width / size.width
		let yRatio: Double = self.height / size.height
		let ratio: Double = min(xRatio, yRatio)
		let width: Double = size.width * ratio
		let height: Double = size.height * ratio
		let x: Double = (self.width - width) / 2.0
		let y: Double = (self.height - height) / 2.0
		
		return CGRect(x: self.origin.x + x, y: self.origin.y + y, width: width, height: height)
	}
	
}

