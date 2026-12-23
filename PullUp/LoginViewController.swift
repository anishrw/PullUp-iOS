//
//  CourtArcDrawer.swift
//  Final Project: PullUp
//  CS371L
//  Created by Ryan Virkar
//

import UIKit
import FirebaseCore
import FirebaseAuth
import FirebaseFirestore

class LoginViewController: UIViewController, UITextFieldDelegate {

    @IBOutlet weak var forgotPasswordButton: UIButton!
    @IBOutlet weak var loginButton: UIButton!
    @IBOutlet weak var emailTextField: UITextField!
    @IBOutlet weak var passwordTextField: UITextField!

    let db = Firestore.firestore()

    override func viewDidLoad() {
        super.viewDidLoad()
        emailTextField.delegate = self
        passwordTextField.delegate = self

        CourtArcDrawer.addCourtArcs(to: view)

        passwordTextField.isSecureTextEntry = true

        // Configure the style for the text fields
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

        // Used generative AI to learn how to change button configuration.
        var config = loginButton.configuration
        var attributedTitle = AttributedString("Login")
        attributedTitle.font = UIFont(name: "DMSans-Bold", size: 24)
        config?.attributedTitle = attributedTitle
        loginButton.configuration = config
        
        config = forgotPasswordButton.configuration
        attributedTitle = AttributedString("Forgot Password?")
        attributedTitle.font = UIFont(name: "DMSans-Bold", size: 16)
        config?.attributedTitle = attributedTitle
        forgotPasswordButton.configuration = config
    }

    @IBAction func loginButtonPressed(_ sender: Any) {
        view.endEditing(true)

        let email = emailTextField.text ?? ""
        let password = passwordTextField.text ?? ""

        // Alert user if there is missing information
        if email.isEmpty || password.isEmpty {
            let alert = UIAlertController(title: "Missing Information", message: "Please enter your email and password.", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            present(alert, animated: true)
            return
        }
        // Sign user in
        Auth.auth().signIn(withEmail: email, password: password) { authResult, error in
            if error != nil {
                let alert = UIAlertController(title: "Invalid Login Credentials", message: "Please check your email and password.", preferredStyle: .alert)
                alert.addAction(UIAlertAction(title: "OK", style: .default))
                self.present(alert, animated: true)
            } else {
                self.loadAppearanceAndOpenHome()
            }
        }
    }
    // This function loads information from the users saved settings
    func loadAppearanceAndOpenHome() {
        guard let userID = Auth.auth().currentUser?.uid else {
            openHome()
            return
        }

        db.collection("users").document(userID).collection("settings").document("preferences").getDocument { document, error in
            if let appearance = document?.data()?["appearance"] as? Int {
                if appearance == 0 {
                    self.view.window?.overrideUserInterfaceStyle = .light
                } else {
                    self.view.window?.overrideUserInterfaceStyle = .dark
                }
            }

            self.openHome()
        }
    }

    // User has logged in, segue is now performed, notifications can begin
    func openHome() {
        passwordTextField.text = ""
        emailTextField.text = ""
        CourtNotificationObserver.shared.startListening()
        // Part of Advay's display name code
        UserDefaults.standard.set(true, forKey: "shouldShowWelcomeMessage")
        performSegue(withIdentifier: "LoginToHome", sender: self)
    }
    
    // allows the user to reset their password
    @IBAction func forgotPasswordButtonPressed(_ sender: Any) {
        // Alert allowing user to provide an email for reset link
        let alert = UIAlertController(
            title: "Password Reset",
            message: "Please enter email for password reset link",
            preferredStyle: .alert)
        
        alert.addTextField() {
            (textField) in
            textField.placeholder = "Enter Email"
        }
        let cancelAction = UIAlertAction(title: "Cancel", style: .cancel)
        let confirmAction = UIAlertAction(title: "Submit", style: .default) {
            (action) in
            let enteredText = alert.textFields![0].text ?? ""
            // attempt to send link
            Auth.auth().sendPasswordReset(withEmail: enteredText) { error in
                
                if let error = error {
                    // alert user that attempt was unsuccesful
                    let errorAlert = UIAlertController(title: "Failed Password Reset", message: error.localizedDescription, preferredStyle: .alert)
                    errorAlert.addAction(UIAlertAction(title: "OK", style: .default))
                    self.present(errorAlert, animated: true)
                } else {
                    // alert user that they have received a reset link
                    let sucessAlert = UIAlertController(title: "Password Reset Link Sent", message: "Check your email for the reset link", preferredStyle: .alert)
                    sucessAlert.addAction(UIAlertAction(title: "OK", style: .default))
                    self.present(sucessAlert, animated: true)
                }
                
            }
        }
        alert.addAction(confirmAction)
        alert.addAction(cancelAction)
        alert.preferredAction = confirmAction
        
        present(alert, animated: true)

    }
    // Called when 'return' key pressed

    func textFieldShouldReturn(_ textField:UITextField) -> Bool {
        textField.resignFirstResponder()
        return true
    }
    // Called when the user clicks on the view outside of the UITextField

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        self.view.endEditing(true)
    }
}
