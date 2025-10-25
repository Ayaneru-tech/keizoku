//
//  HomeView.swift
//  Keizoku SwiftUI
//
//  Created by Ayane  Tanigawa on 2025/08/08.
//

import SwiftUI

struct HomeView: View {
    @State private var mokuhyo = ""
  
    
    var body: some View {
        VStack {
            TextField("目標を入力", text: $mokuhyo)
                .autocorrectionDisabled()
                .onSubmit {
                    if !mokuhyo.isEmpty {
                        mokuhyo = ""
                        
                    }
                }
            Text(mokuhyo)
                .font(.headline)
            CalendarView()
        }
        .padding()
    }
}


#Preview {
   HomeView()
}
 
