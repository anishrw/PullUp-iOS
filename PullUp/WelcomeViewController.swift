//
//  CourtArcDrawer.swift
//  Final Project: PullUp
//  CS371L
//  Created by Ryan Virkar on 7/25/26.
//

import UIKit

class WelcomeViewController: UIViewController {
    var animationHasOccured = false

    
    @IBOutlet weak var loginButton: UIButton!
    @IBOutlet weak var pullVerticalConstraint: NSLayoutConstraint!
    @IBOutlet weak var headingLabel: UILabel!
    @IBOutlet weak var createAccountButton: UIButton!
    
    override func viewDidLoad() {
        super.viewDidLoad()
        CourtArcDrawer.addCourtArcs(to: view)
        // Part of the pull up animation (Start with label off the screen)
        pullVerticalConstraint.constant += view.bounds.height
        view.layoutIfNeeded()
        
        // Configures the style of the buttons
        var loginConfig = loginButton.configuration
        var loginTitle = AttributedString("Login")
        loginTitle.font = UIFont(name: "DMSans-Bold", size: 24) ?? .boldSystemFont(ofSize: 24)
        loginConfig?.attributedTitle = loginTitle
        loginButton.configuration = loginConfig

        var createConfig = createAccountButton.configuration
        var createTitle = AttributedString("Create Account")
        createTitle.font = UIFont(name: "DMSans-Bold", size: 24) ?? .boldSystemFont(ofSize: 24)
        createConfig?.attributedTitle = createTitle
        createAccountButton.configuration = createConfig
        createAccountButton.layer.borderWidth = 2.0
        createAccountButton.layer.borderColor = UIColor(named: "PrimaryText")?.cgColor
        loginButton.layer.borderWidth = 2.0
        loginButton.layer.borderColor = UIColor(named: "BackgroundColor")?.cgColor
        
        UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            if (error != nil) {
                print("Error")
            }
        }
    }
    
    // launch the animation
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard !animationHasOccured else  {return}
        
        animationHasOccured = true
        UIView.animate(withDuration: 1.5, delay: 0.0, options: .curveEaseOut, animations: {
            self.pullVerticalConstraint.constant -= self.view.bounds.height
            self.view.layoutIfNeeded()
        }, completion: nil)
    }
    
    @IBAction func createAccountButtonPressed(_ sender: UIButton) {
    }
}
