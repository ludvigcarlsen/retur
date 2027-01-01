//
//  TripWidgetSmall.swift
//  TripWidget
//
//  Created by Ludvig Marcel Carlsen on 25/05/2023.
//

import Foundation
import WidgetKit
import SwiftUI


struct TripWidgetSmall : View {
    var entry: TripWidgetProvider.Entry
    
    var body: some View {
        switch entry.type {
        case .standard:
            SmallStandard(data: entry.widgetData)
        case .expired:
            SmallExpired(message: String(localized: "Refresh"), data: entry.widgetData)
        case .noTrips:
            SmallExpired(message: String(localized: "No departures"), data: entry.widgetData)
        case .noData:
            EmptyView(message: String(localized: "Get started"))
        case .error:
            SmallExpired(message: entry.message!, data: entry.widgetData)
        }
    }
}

private struct SmallExpired : View {
    let message: String
    var data: TripWidgetData
    
    var body: some View {
        VStack(alignment: .center, spacing: 0) {
            swapWrapperView() {
                HStack() {
                    VStack(spacing: 0) {
                        Image("dot").resizable().scaledToFit().frame(width: 8)
                        Rectangle()
                            .fill(Color.railLine)
                            .frame(width: 1)
                        Image("pin").resizable().scaledToFit().frame(width: 8).foregroundColor(Color.railLine)
                    }
                    VStack( alignment: HorizontalAlignment.leading) {
                        Text(data.from).bold()
                        Spacer()
                        Text(data.to).opacity(0.7)
                    }
                }
                .frame(height: 26)
            }
            .invalidateIfAvailable()

            Spacer()
            refreshButton() {
                refreshLabel(message)
            }
            Spacer()
           
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(EdgeInsets(top: 15, leading: 5, bottom: 15, trailing: 5))
        .foregroundColor(.onWidgetBackground)
        .font(.system(size: 12))
        .widgetBackground(Color.widgetBackground)
    }
}

private struct SmallStandard : View {
    var data: TripWidgetData
    
    var body: some View {
        let legs = data.trip!.legs
        let prefix = 3
        
        VStack(alignment: .center, spacing: 4) {
            
            swapWrapperView() {
                HStack() {
                    VStack(spacing: 0) {
                        Image("dot").resizable().scaledToFit().frame(width: 8)
                        Rectangle()
                            .fill(Color.railLine)
                            .frame(width: 1)
                        Image("pin").resizable().scaledToFit().frame(width: 8).foregroundColor(Color.railLine)
                    }
                    VStack( alignment: HorizontalAlignment.leading) {
                        Text(data.from).bold()
                        Spacer()
                        Text(data.to).opacity(0.7)
                    }
                }
                .frame(height: 26)
            }
            .invalidateIfAvailable()
            
            Spacer()
            
            refreshWrapperView() {
                VStack(spacing: 0) {
                    Text(isoDateTohhmm(isoDate: legs[0].expectedStartTime)).font(.largeTitle).bold().padding(EdgeInsets.init(top: -5, leading: 0, bottom: -2, trailing: 0))
                    TimerText(startTime: legs[0].expectedStartTime, width: 60, opacity: 0.7, alignment: .center)
                }
            }
            .id(data.id)
            .transitionifAvailable()
            
            
            Spacer()
           
            HStack(spacing: 2) {
                let firstLeg = legs[0]
                if (legs.count == 1) {
                    TransportModeCard(mode: firstLeg.mode, publicCode: firstLeg.line?.publicCode, destinationDisplay: firstLeg.fromEstimatedCall!.destinationDisplay.frontText)
                }
                
                else {
                    ForEach(legs.indices.prefix(prefix), id: \.self) { index in
                        TransportModeCard(mode: legs[index].mode, publicCode: legs[index].line?.publicCode)
                    }
                    if (prefix == legs.count - 1) {
                        let leg = legs[prefix]
                        TransportModeCard(mode: leg.mode, publicCode: leg.line?.publicCode)
                    } else if (prefix < legs.count) {
                        OverflowCard(count: legs.count - prefix)
                    }
                }
            }
            .id(data.id)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(15)
        .foregroundColor(.onWidgetBackground)
        .font(.system(size: 12))
        .widgetBackground(Color.widgetBackground)
    }
}

@available(iOS 17.0, *)
#Preview(as: WidgetFamily.systemSmall) {
    TripWidget()
} timeline: {
    TripWidgetEntry.previewEntry1
    TripWidgetEntry.previewEntry2
    TripWidgetEntry.previewEntryExpired
}
