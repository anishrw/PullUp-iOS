//
//  CourtArcDrawer.swift
//  Final Project: PullUp
//  CS371L
//  Created by Ryan Virkar on 7/25/26.
//


import UIKit
import FirebaseCore
import FirebaseAuth
import FirebaseFirestore

class CreateAccountViewController: UIViewController {
    @IBOutlet weak var emailTextField: UITextField!
    
    @IBOutlet weak var displayTextField: UITextField!
    @IBOutlet weak var passwordTextField: UITextField!
    
    @IBOutlet weak var confirmTextField: UITextField!
    
    @IBOutlet weak var createAccountButton: UIButton!
    override func viewDidLoad() {
        super.viewDidLoad()
        CourtArcDrawer.addCourtArcs(to: view)
        
        passwordTextField.isSecureTextEntry = true
        confirmTextField.isSecureTextEntry = true
        
        // Configure the style of the textfields
        emailTextField.borderStyle = .roundedRect
        emailTextField.layer.borderWidth = 2
        emailTextField.layer.borderColor = UIColor(named: "TextFieldBorder")?.cgColor
        emailTextField.layer.cornerRadius = 15
        emailTextField.clipsToBounds = true
        
        passwordTextField.borderStyle = .roundedRect
        passwordTextField.layer.borderWidth = 2
        passwordTextField.layer.borderColor = UIColor(named: "TextFieldBorder")?.cgColor
        passwordTextField.layer.cornerRadius = 15
        passwordTextField.clipsToBounds = true
        
        confirmTextField.borderStyle = .roundedRect
        confirmTextField.layer.borderWidth = 2
        confirmTextField.layer.borderColor = UIColor(named: "TextFieldBorder")?.cgColor
        confirmTextField.layer.cornerRadius = 15
        confirmTextField.clipsToBounds = true
        
        displayTextField.borderStyle = .roundedRect
        displayTextField.layer.borderWidth = 2
        displayTextField.layer.borderColor = UIColor(named: "TextFieldBorder")?.cgColor
        displayTextField.layer.cornerRadius = 15
        displayTextField.clipsToBounds = true
        
        var createConfig = createAccountButton.configuration
        var createTitle = AttributedString("Create Account")
        createTitle.font = UIFont(name: "DMSans-Bold", size: 24) ?? .boldSystemFont(ofSize: 24)
        createConfig?.attributedTitle = createTitle
        createAccountButton.configuration = createConfig
    }
    
    // Log the user into their account
    @IBAction func createButtonPressed(_ sender: Any) {
        if passwordTextField.text == confirmTextField.text {
            Auth.auth().createUser(withEmail: emailTextField.text!, password: passwordTextField.text!) { authResult, error in
                if let error = error as NSError? {
                    let alert = UIAlertController(title: "Account Creation Failed", message: error.localizedDescription, preferredStyle: .alert)
                    alert.addAction(UIAlertAction(title: "OK", style: .default))
                    self.present(alert, animated: true)
                    
                } else {
                    guard let userID = authResult?.user.uid else {
                        return
                    }
                    // Save the display name that the user has created
                    let displayName = self.displayTextField.text ?? ""
                    
                    let settingsData: [String: Any] = [
                        "displayName": displayName,
                        "updatedAt": FieldValue.serverTimestamp()
                    ]
                    
                    Firestore.firestore()
                        .collection("users")
                        .document(userID)
                        .collection("settings")
                        .document("preferences")
                        .setData(settingsData, merge: true) { error in
                            if let error = error {
                                let alert = UIAlertController(title: "Account Creation Failed", message: error.localizedDescription, preferredStyle: .alert)
                                alert.addAction(UIAlertAction(title: "OK", style: .default))
                                self.present(alert, animated: true)
                                return
                            }
                            UserDefaults.standard.set(true, forKey: "shouldShowWelcomeMessage")
                            self.performSegue(withIdentifier: "CreateToHome", sender: self)
                            self.confirmTextField.text = ""
                            self.passwordTextField.text = ""
                            self.emailTextField.text = ""
                        }
                }
            }
        } else {
            let alert = UIAlertController(title: "Account Creation Failed", message: "Passwords do not match", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            self.present(alert, animated: true)
        }
    }
}
