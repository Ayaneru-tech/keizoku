//
//  Plan.swift
//  Keizoku SwiftUI
//
//  Created by Ayane  Tanigawa on 2025/11/20.
//

import SwiftUI

struct Plan{
    
}

struct Event{
    var title: String
    var date: Date
}

struct EditEventView: View {
    @State var event: Event
    var onSave: (Event) -> Void
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationView {
            Form {
        TextField("タイトル", text: $event.title)
          DatePicker("日付", selection: $event.date, displayedComponents: .date)
            }
            .navigationTitle("予定の編集")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        onSave(event)
                        dismiss()
                    }
                }

                ToolbarItem(placement: .cancellationAction) {
                    Button("キャンセル") {
                        dismiss()
                    }
                }
            }
        }
    }
}

#Preview{
    EditEventView(event: Event(title: "予定"
                               , date: Date())) { _ in }
}
