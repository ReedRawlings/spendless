//
//  PanicButtonWidgetBundle.swift
//  PanicButtonWidget
//
//  Created by Reed Rawlings on 12/1/25.
//

import WidgetKit
import SwiftUI

@main
struct PanicButtonWidgetBundle: WidgetBundle {
    var body: some Widget {
        PanicButtonWidget()
        PanicButtonWidgetControl()
        TemporaryAccessActivityWidget()
    }
}
