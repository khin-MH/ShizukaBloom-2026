//
//  FiveMinuteTimePicker.swift
//  Shizuka Bloom
//

import SwiftUI
import UIKit

struct FiveMinuteTimePicker: UIViewRepresentable {
    @Binding var date: Date

    /// 今日の場合：今以降のみ選択可
    var minimumDate: Date?

    func makeUIView(context: Context) -> UIDatePicker {
        let picker = UIDatePicker()
        picker.datePickerMode = .time
        picker.preferredDatePickerStyle = .wheels

        picker.minuteInterval = 5          // ✅ 5分刻み
        picker.date = roundedTo5Min(date)  // 初期値も丸める
        picker.minimumDate = minimumDate

        picker.addTarget(
            context.coordinator,
            action: #selector(Coordinator.changed(_:)),
            for: .valueChanged
        )
        return picker
    }

    func updateUIView(_ uiView: UIDatePicker, context: Context) {
        uiView.minuteInterval = 5
        uiView.minimumDate = minimumDate

        let rounded = roundedTo5Min(date)
        if uiView.date != rounded {
            uiView.date = rounded
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    final class Coordinator: NSObject {
        let parent: FiveMinuteTimePicker
        init(_ parent: FiveMinuteTimePicker) {
            self.parent = parent
        }

        @objc func changed(_ sender: UIDatePicker) {
            parent.date = parent.roundedTo5Min(sender.date)
        }
    }

    // MARK: - Utility
    private func roundedTo5Min(_ date: Date) -> Date {
        let cal = Calendar.current
        let comps = cal.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        let minute = (comps.minute ?? 0) / 5 * 5

        return cal.date(
            bySettingHour: comps.hour ?? 0,
            minute: minute,
            second: 0,
            of: date
        ) ?? date
    }
}
