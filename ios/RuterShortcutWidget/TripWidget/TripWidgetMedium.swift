//
//  TripWidgetMedium.swift
//  TripWidget
//
//  Created by Ludvig Marcel Carlsen on 25/05/2023.
//

import Foundation
import WidgetKit
import SwiftUI

struct TripWidgetMedium : View {
    var entry: TripWidgetProvider.Entry
    
    var body: some View {
        switch entry.type {
        case .standard:
            MediumStandard(data: entry.widgetData)
        case .expired:
            MediumExpired(message: String(localized: "Refresh"), data: entry.widgetData)
        case .noTrips:
            MediumExpired(message: String(localized: "No departures"), data: entry.widgetData)
        case .noData:
            EmptyView(message: String(localized: "Get started"))
        case .error:
            MediumExpired(message: entry.message!, data: entry.widgetData)
        }
    }
}


private struct MediumStandard : View {
    var data: TripWidgetData
    
    var body: some View {
        let trip = data.trip!
        let legs = trip.legs
        let prefix = 4
        
        VStack(alignment: .center) {
            Spacer()
            HStack() {
                refreshWrapperView() {
                    VStack(alignment: HorizontalAlignment.trailing, spacing: 0) {
                        Text(isoDateTohhmm(isoDate: legs[0].expectedStartTime)).font(.largeTitle).bold().frame(height: 40)
                        TimerText(startTime: legs[0].expectedStartTime, width: 60, opacity: 0.7, alignment: .trailing)
                    
                        Spacer()
                        Text(isoDateTohhmm(isoDate: data.trip!.expectedEndTime)).font(.subheadline).bold().frame(height: 40)
                    }
                }
                .id(data.id)
                .transitionifAvailable()
                
                swapWrapperView() {
                    VStack(spacing: 0) {
                        Spacer()
                        Image("dot").resizable().scaledToFit().frame(width: 8)
                        Rectangle()
                            .fill(Color.railLine)
                            .frame(width: 1)
                        Image("pin").resizable().scaledToFit().frame(width: 8).foregroundColor(Color.railLine)
                        Spacer()
                    }
                    .padding(.horizontal, 5)
                    .padding(.vertical, 10)
                    
                    VStack(alignment: HorizontalAlignment.leading, spacing: 0) {
                        Text(data.from).font(.subheadline).bold().frame(height: 40)
                        Spacer()
                        Text(data.to).font(.subheadline).bold().frame(height: 40)
                    }
                }
                .invalidateIfAvailable()
            }
            
            Spacer()
            
            HStack(spacing: 2) {
                let firstLeg = legs[0]
                if (legs.count == 1) {
                    TransportModeCard(mode: firstLeg.mode, publicCode: firstLeg.line?.publicCode, destinationDisplay: firstLeg.fromEstimatedCall!.destinationDisplay.frontText)
                }
                
                else {
                    ForEach(legs.indices.prefix(2), id: \.self) { index in
                        let leg = legs[index]
                        TransportModeCard(mode: leg.mode, publicCode: leg.line?.publicCode, destinationDisplay: leg.fromEstimatedCall?.destinationDisplay.frontText)
                    }
                    ForEach(legs.indices.dropFirst(2).prefix(prefix-2), id: \.self) { index in
                        let leg = legs[index]
                        TransportModeCard(mode: leg.mode, publicCode: leg.line?.publicCode)
                    }
                    
                    if (prefix == legs.count - 1) {
                        let leg = legs[prefix]
                        TransportModeCard(mode: leg.mode, publicCode: leg.line?.publicCode)
                    } else if (prefix < legs.count) {
                        OverflowCard(count: legs.count - prefix)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(15)
        .foregroundColor(.onWidgetBackground)
        .font(.system(size: 12))
        .widgetBackground(Color.widgetBackground)
    }
      
}

private struct MediumExpired : View {
    var message: String
    var data: TripWidgetData
    
    var body: some View {
        VStack() {
            HStack() {
                VStack(alignment: HorizontalAlignment.trailing, spacing: 0) {
                    refreshButton() {
                        refreshLabel(message)
                    }
                }
                swapWrapperView() {
                    VStack(spacing: 0) {
                        Spacer()
                        Image("dot").resizable().scaledToFit().frame(width: 8)
                        Rectangle()
                            .fill(Color.railLine)
                            .frame(width: 1)
                        Image("pin").resizable().scaledToFit().frame(width: 8).foregroundColor(Color.railLine)
                        Spacer()
                    }
                    .padding(.horizontal, 5)
                    .padding(.vertical, 10)
                    
                    VStack(alignment: HorizontalAlignment.leading, spacing: 0) {
                        Text(data.from).font(.subheadline).bold().frame(height: 40)
                        Spacer()
                        Text(data.to).font(.subheadline).bold().frame(height: 40)
                    }
                }
                .invalidateIfAvailable()
            }
            .frame(maxHeight: 60)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(EdgeInsets(top: 20, leading: 5, bottom: 20, trailing: 5))
        .foregroundColor(.onWidgetBackground)
        .font(.system(size: 12))
        .widgetBackground(Color.widgetBackground)
    }
}

@available(iOS 17.0, *)
#Preview(as: WidgetFamily.systemMedium) {
    TripWidget()
} timeline: {
    TripWidgetEntry.previewEntry1
    TripWidgetEntry.previewEntry2
    TripWidgetEntry.previewEntryExpired
}
