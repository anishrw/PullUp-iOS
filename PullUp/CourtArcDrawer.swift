//
//  CourtArcDrawer.swift
//  Final Project: PullUp
//  CS371L
//  Created by Ryan Virkar on 7/25/26.
//

import Foundation
import UIKit

class CourtArcDrawer {
    
    // Add court Arcs to the UI of a UIView that calls this function
    static func addCourtArcs(to view: UIView){
        let arc1 = makeArc(radius: 260, color: UIColor(named: "SecondaryText")!, opacity: 0.3, view: view)
        let arc2 = makeArc(radius: 200, color: UIColor(named: "PrimaryButtons")!, opacity: 0.3, view: view)

        view.layer.insertSublayer(arc1, at: 0)
        view.layer.insertSublayer(arc2, at: 0)
    }
    
    private static func makeArc(radius: CGFloat, color: UIColor, opacity: CGFloat, view: UIView) -> CAShapeLayer {
        // Used Generative AI to figure out how to make the arcs appear on the screen
        let center = CGPoint(x: view.bounds.midX, y: view.bounds.maxY + 120)
        
        let path = UIBezierPath(arcCenter: center, radius: radius, startAngle: 0, endAngle: .pi * 2, clockwise: true)
        
        let layer = CAShapeLayer()
        layer.path = path.cgPath
        layer.strokeColor = color.cgColor
        layer.fillColor = UIColor.clear.cgColor
        layer.lineWidth = 4
        layer.opacity = Float(opacity)
        
        return layer
    }
    
}
