//
//  ContentView.swift
//  DTEK
//
//  Created by Vitaliy on 16.11.2025.
//

import SwiftUI

struct ShutdownScheduleView: View {
    
    @ObservedObject var viewModel = ShutdownScheduleVM()
    
    @State private var selection: Int = 0
    
    var body: some View {
        
        if let data = viewModel.getData(selection), data.count == 24 {
            
            Picker(selection: $selection) {
                Text("Сьогодні").tag(0)
                Text("Завтра").tag(1)
            } label: {
                
            }
            .pickerStyle(.segmented)
            .padding()
            
            HStack {
                
                    VStack {
                            ForEach(Array(1...12), id: \.self) { index in
                                hourComponent(hour: index, value: data[index - 1])
                            }
                    }
                    
                    VStack {
                            ForEach(Array(13...24), id: \.self) { index in
                                hourComponent(hour: index, value: data[index - 1])
                            }
                    }
            }
            .padding()
            
            Button {
                viewModel.loadData()
            } label: {
                Text("Оновити")
            }

        } else {
            
            VStack(spacing: 30) {
                
                
                if let error = viewModel.error {
                    Text(error)
                    Button {
                        viewModel.loadData()
                    } label: {
                        Text("Повторити")
                    }

                } else {
                    ProgressView()
                }
            }
            .padding()
        }
    }
    
    @ViewBuilder
    private func hourComponent(hour: Int, value: Datum) -> some View {
        
        VStack {
            switch value {
            case .first:
                hourComponentFirst(from: hour - 1, to: hour)
            case .no:
                hourComponentNo(from: hour - 1, to: hour)
            case .second:
                hourComponentSecond(from: hour - 1, to: hour)
            case .yes:
                hourComponentYes(from: hour - 1, to: hour)
            }
        }
        .border(Color.black, width: 1)
    }
    
    @ViewBuilder
    private func hourComponentFirst(from: Int, to: Int) -> some View {
        
        ZStack {
            VStack(spacing: 0) {
                Rectangle()
                    .foregroundColor(Color.gray)
                Rectangle()
                    .foregroundColor(Color.white)
            }
            Text("\(from) - \(to)")
                .foregroundColor(.black)
        }
    }
    
    @ViewBuilder
    private func hourComponentNo(from: Int, to: Int) -> some View {
        
        ZStack {
            VStack(spacing: 0) {
                Rectangle()
                    .foregroundColor(Color.gray)
            }
            Text("\(from) - \(to)")
                .foregroundColor(.black)
        }
    }
    
    @ViewBuilder
    private func hourComponentSecond(from: Int, to: Int) -> some View {
        
        ZStack {
            VStack(spacing: 0) {
                Rectangle()
                    .foregroundColor(Color.white)
                Rectangle()
                    .foregroundColor(Color.gray)
            }
            Text("\(from) - \(to)")
                .foregroundColor(.black)
        }
    }
    
    @ViewBuilder
    private func hourComponentYes(from: Int, to: Int) -> some View {
        
        ZStack {
            VStack(spacing: 0) {
                Rectangle()
                    .foregroundColor(Color.white)
            }
            Text("\(from) - \(to)")
                .foregroundColor(.black)
        }
    }
}

#Preview {
    ShutdownScheduleView()
}
