//  Project: Pull Up
//  Author: Advay Manjunath
//  Course: CS371L

import UIKit
import FirebaseAuth
import FirebaseFirestore

class SettingsViewController: UIViewController {

    @IBOutlet weak var appearanceSegmentedControl: UISegmentedControl!
    @IBOutlet weak var sortSegmentedControl: UISegmentedControl!
    @IBOutlet weak var displayNameTextField: UITextField!

    let db = Firestore.firestore()

    override func viewDidLoad() {
        super.viewDidLoad()

        title = "Settings"
        displayNameTextField.placeholder = "Enter display name"
        appearanceSegmentedControl.selectedSegmentIndex = 0
        sortSegmentedControl.selectedSegmentIndex = 0
        updateSortColor()
        loadUserSettings()

        // Dismisses the keyboard when the user taps outside the text field.
        let tapRecognizer = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        tapRecognizer.cancelsTouchesInView = false
        view.addGestureRecognizer(tapRecognizer)
        
        // Sets the style for text field
        displayNameTextField.borderStyle = .roundedRect
        displayNameTextField.layer.borderWidth = 2
        displayNameTextField.layer.borderColor = UIColor(named: "TextFieldBorder")?.cgColor
        displayNameTextField.layer.cornerRadius = 15
        displayNameTextField.clipsToBounds = true
    }

    // Dismisses the keyboard from the current text field.
    @objc func dismissKeyboard() {
        view.endEditing(true)
    }

    // Applies the selected light or dark appearance.
    @IBAction func appearanceChanged(_ sender: UISegmentedControl) {
        applyAppearance()
    }

    // Changes the selected color for the court sorting option.
    @IBAction func sortChanged(_ sender: UISegmentedControl) {
        updateSortColor()
    }

    // Saves the current settings for the logged in user.
    @IBAction func saveSettingsButtonPressed(_ sender: UIButton) {
        view.endEditing(true)
        saveUserSettings()
    }

    // Signs the current user out and returns to the welcome screen.
    @IBAction func logoutButtonPressed(_ sender: UIButton) {
        do {
            try Auth.auth().signOut()
        } catch {
            print("Sign out error")
        }
        CourtNotificationObserver.shared.stopListening()
        performSegue(withIdentifier: "SignOut2Home", sender: self)
    }

    // Loads the current user's settings from Firestore.
    func loadUserSettings() {
        guard let userID = Auth.auth().currentUser?.uid else {
            showLoginError()
            return
        }

        db.collection("users").document(userID).collection("settings").document("preferences").getDocument {document, error in
            if let error = error {
                self.showDatabaseError(message: error.localizedDescription)
                return
            }

            guard let data = document?.data() else {
                return
            }

            if let appearance = data["appearance"] as? Int {
                self.appearanceSegmentedControl.selectedSegmentIndex = appearance
                self.applyAppearance()
            }

            if let defaultSort = data["defaultSort"] as? Int {
                self.sortSegmentedControl.selectedSegmentIndex = defaultSort
                self.updateSortColor()
                UserDefaults.standard.set(defaultSort, forKey: "defaultSort")
            }

            if let displayName = data["displayName"] as? String {
                self.displayNameTextField.text = displayName
            }
        }
    }

    // Saves appearance, sorting, and display name settings to Firestore.
    func saveUserSettings() {
        guard let userID = Auth.auth().currentUser?.uid else {
            showLoginError()
            return
        }

        let displayName = displayNameTextField.text ?? ""
        UserDefaults.standard.set(sortSegmentedControl.selectedSegmentIndex, forKey: "defaultSort")

        let settingsData: [String: Any] = [
            "appearance": appearanceSegmentedControl.selectedSegmentIndex,
            "defaultSort": sortSegmentedControl.selectedSegmentIndex,
            "displayName": displayName,
            "updatedAt": FieldValue.serverTimestamp()
        ]

        db.collection("users").document(userID).collection("settings").document("preferences").setData(settingsData, merge: true) { error in
            if let error = error {
                self.showDatabaseError(message: error.localizedDescription)
                return
            }

            self.showSaveFlash()
        }
    }

    // Changes the app between light and dark mode.
    func applyAppearance() {
        guard let window = view.window else {
            return
        }

        UIView.transition(with: window, duration: 0.4, options: .transitionCrossDissolve) {
            if self.appearanceSegmentedControl.selectedSegmentIndex == 0 {
                window.overrideUserInterfaceStyle = .light
            } else {
                window.overrideUserInterfaceStyle = .dark
            }
        }
    }

    // Changes the color of the selected sorting option.
    func updateSortColor() {
        if sortSegmentedControl.selectedSegmentIndex == 0 {
            sortSegmentedControl.selectedSegmentTintColor = .systemYellow
        } else {
            sortSegmentedControl.selectedSegmentTintColor = .systemGreen
        }
    }

    // Displays an alert when there is no logged in user.
    func showLoginError() {
        let alert = UIAlertController(title: "Not Logged In", message: "Please log in before saving settings.", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    // Displays an alert when Firestore returns an error.
    func showDatabaseError(message: String) {
        let alert = UIAlertController(title: "Database Error", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    // Shows a brief green flash after the settings are saved.
    func showSaveFlash() {
        let originalColor = view.backgroundColor
        view.backgroundColor = UIColor.systemGreen.withAlphaComponent(0.35)

        UIView.animate(withDuration: 1.0) {
            self.view.backgroundColor = originalColor
        }
    }
}

