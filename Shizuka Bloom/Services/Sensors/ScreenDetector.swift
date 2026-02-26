//
//  ScreenDetector.swift
//  Shizuka Bloom
//
//  Created by cmStudent on 2026/01/15.
//

import Foundation
import UIKit

final class ScreenDetector: ObservableObject {
    @Published private(set) var state: ScreenState = .active

    private var observers: [NSObjectProtocol] = []

    func start() {
        stop()

        let nc = NotificationCenter.default

        observers.append(nc.addObserver(forName: UIApplication.willResignActiveNotification, object: nil, queue: .main) { [weak self] _ in
            self?.state = .background
        })
        observers.append(nc.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in
            self?.state = .active
        })

        // ロック検知に近い（端末ロックで protected data が使えなくなる）
        observers.append(nc.addObserver(forName: UIApplication.protectedDataWillBecomeUnavailableNotification, object: nil, queue: .main) { [weak self] _ in
            self?.state = .locked
        })
        observers.append(nc.addObserver(forName: UIApplication.protectedDataDidBecomeAvailableNotification, object: nil, queue: .main) { [weak self] _ in
            self?.state = .active
        })
    }

    func stop() {
        observers.forEach { NotificationCenter.default.removeObserver($0) }
        observers.removeAll()
    }
}
