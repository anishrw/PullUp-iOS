//  Project: Pull Up
//  Author: Advay Manjunath
//  Course: CS371L

import UIKit
import MapKit
import CoreLocation
import FirebaseAuth
import FirebaseFirestore

class AddCourtViewController: UIViewController, MKMapViewDelegate, CLLocationManagerDelegate, UITextFieldDelegate {

    @IBOutlet weak var courtNameTextField: UITextField!
    @IBOutlet weak var addressTextField: UITextField!
    @IBOutlet weak var hoursTextField: UITextField!
    @IBOutlet weak var numberOfHoopsTextField: UITextField!
    @IBOutlet weak var courtLocationTextField: UITextField!
    @IBOutlet weak var mapView: MKMapView!

    let db = Firestore.firestore()

    var locationManager: CLLocationManager = CLLocationManager()
    var selectedPin: MKPointAnnotation?
    var zoomedToUser = false

    // Sets up the text fields, map, and location services.
    override func viewDidLoad() {
        super.viewDidLoad()

        title = "Add Court"
        courtNameTextField.delegate = self
        addressTextField.delegate = self
        hoursTextField.delegate = self
        numberOfHoopsTextField.delegate = self

        courtNameTextField.placeholder = "Court name"
        addressTextField.placeholder = "Address"
        hoursTextField.placeholder = "Hours of Operation"
        numberOfHoopsTextField.placeholder = "Number"
        courtLocationTextField.placeholder = "Tap the map to set location"
        courtLocationTextField.isUserInteractionEnabled = false

        mapView.delegate = self
        mapView.showsUserLocation = true

        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        locationManager.requestWhenInUseAuthorization()
        locationManager.startUpdatingLocation()
        
        // Sets the style for all of the text fields
        courtNameTextField.borderStyle = .roundedRect
        courtNameTextField.layer.borderWidth = 2
        courtNameTextField.layer.borderColor = UIColor(named: "TextFieldBorder")?.cgColor
        courtNameTextField.layer.cornerRadius = 15
        courtNameTextField.clipsToBounds = true
        
        addressTextField.borderStyle = .roundedRect
        addressTextField.layer.borderWidth = 2
        addressTextField.layer.borderColor = UIColor(named: "TextFieldBorder")?.cgColor
        addressTextField.layer.cornerRadius = 15
        addressTextField.clipsToBounds = true
        
        hoursTextField.borderStyle = .roundedRect
        hoursTextField.layer.borderWidth = 2
        hoursTextField.layer.borderColor = UIColor(named: "TextFieldBorder")?.cgColor
        hoursTextField.layer.cornerRadius = 15
        hoursTextField.clipsToBounds = true
        
        numberOfHoopsTextField.borderStyle = .roundedRect
        numberOfHoopsTextField.layer.borderWidth = 2
        numberOfHoopsTextField.layer.borderColor = UIColor(named: "TextFieldBorder")?.cgColor
        numberOfHoopsTextField.layer.cornerRadius = 15
        numberOfHoopsTextField.clipsToBounds = true
        
        courtLocationTextField.borderStyle = .roundedRect
        courtLocationTextField.layer.borderWidth = 2
        courtLocationTextField.layer.borderColor = UIColor(named: "TextFieldBorder")?.cgColor
        courtLocationTextField.layer.cornerRadius = 15
        courtLocationTextField.clipsToBounds = true

        let tapRecognizer = UITapGestureRecognizer(target: self, action: #selector(mapTapped(recognizer:)))
        mapView.addGestureRecognizer(tapRecognizer)
    }

    // Places a pin at the location selected by the user.
    @objc func mapTapped(recognizer: UITapGestureRecognizer) {
        let point = recognizer.location(in: mapView)
        let coordinate = mapView.convert(point, toCoordinateFrom: mapView)

        if selectedPin != nil {
            mapView.removeAnnotation(selectedPin!)
        }

        let pin = MKPointAnnotation()
        pin.coordinate = coordinate
        pin.title = "New Court"

        mapView.addAnnotation(pin)
        selectedPin = pin

        courtLocationTextField.text = String(format: "%.4f, %.4f", coordinate.latitude, coordinate.longitude)
    }

    // Centers the map on the user's current location once.
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        if zoomedToUser {
            return
        }

        guard let latestLocation = locations.last else {
            return
        }

        zoomedToUser = true

        let region = MKCoordinateRegion(
            center: latestLocation.coordinate,
            latitudinalMeters: 2000.0,
            longitudinalMeters: 2000.0
        )

        mapView.setRegion(region, animated: true)
    }

    // Validates the court information before saving it.
    @IBAction func saveButtonPressed(_ sender: UIButton) {
        view.endEditing(true)

        let courtName = courtNameTextField.text ?? ""
        let address = addressTextField.text ?? ""
        let hours = hoursTextField.text ?? ""
        let numberOfHoops = numberOfHoopsTextField.text ?? ""

        if courtName.isEmpty {
            showSimpleAlert(on: self, title: "Missing Court Name", message: "Please enter the court name.")
        } else if address.isEmpty {
            showSimpleAlert(on: self, title: "Missing Address", message: "Please enter the court address.")
        } else if hours.isEmpty {
            showSimpleAlert(on: self, title: "Missing Hours", message: "Please enter the court hours.")
        } else if numberOfHoops.isEmpty {
            showSimpleAlert(on: self, title: "Missing Number of Hoops", message: "Please enter the number of hoops.")
        } else if Int(numberOfHoops) == nil {
            showSimpleAlert(on: self, title: "Invalid Number of Hoops", message: "Please enter a number for the hoops.")
        } else if selectedPin == nil {
            showSimpleAlert(on: self, title: "Missing Court Location", message: "Please tap the map to set the court location.")
        } else {
            saveCourt(
                courtName: courtName,
                address: address,
                hours: hours,
                numberOfHoops: Int(numberOfHoops)!
            )
        }
    }

    // Cancels the form and returns to the map screen.
    @IBAction func cancelButtonPressed(_ sender: UIButton) {
        view.endEditing(true)
        returnToMap()
    }

    // Saves the court to the shared courts collection and the user's saved courts collection.
    func saveCourt(courtName: String, address: String, hours: String, numberOfHoops: Int) {
        guard let userID = Auth.auth().currentUser?.uid else {
            showSimpleAlert(on: self, title: "Not Logged In", message: "Please log in before adding a court.")
            return
        }

        guard let coordinate = selectedPin?.coordinate else {
            return
        }

        let courtReference = db.collection("courts").document()
        let savedCourtReference = db.collection("users").document(userID).collection("savedCourts").document(courtReference.documentID)

        let courtData: [String: Any] = [
            "name": courtName,
            "address": address,
            "hours": hours,
            "hoops": numberOfHoops,
            "latitude": coordinate.latitude,
            "longitude": coordinate.longitude,
            "status": "No Recent Report",
            "createdBy": userID,
            "createdAt": FieldValue.serverTimestamp()
        ]

        let savedCourtData: [String: Any] = [
            "courtID": courtReference.documentID,
            "name": courtName,
            "address": address,
            "status": "No Recent Report",
            "createdAt": FieldValue.serverTimestamp()
        ]
        
        CourtNotificationObserver.shared.addListener(for: courtReference.documentID)

        let batch = db.batch()

        batch.setData(courtData, forDocument: courtReference)
        batch.setData(savedCourtData, forDocument: savedCourtReference)

        batch.commit { error in
            if let error = error {
                showSimpleAlert(on: self, title: "Save Error", message: error.localizedDescription)
                return
            }

            print("Document added with ID: \(courtReference.documentID)")
            self.clearTextFields()
            self.showSaveAnimation(courtName: courtName) {
                self.openMyCourtsTab()
            }
        }
    }

    // Returns to the previous map screen.
    func returnToMap() {
        if let navigationController = navigationController,
           navigationController.viewControllers.first !== self {

            navigationController.popViewController(animated: true)
        } else {
            dismiss(animated: true)
        }
    }

    // Opens the existing My Courts tab while keeping the tab bar visible.
    func openMyCourtsTab() {
        let existingTabBarController =
            tabBarController ??
            presentingViewController?.tabBarController ??
            presentingViewController as? UITabBarController

        if presentedViewController != nil || presentingViewController != nil {
            dismiss(animated: true) {
                existingTabBarController?.selectedIndex = 3
            }
        } else if let navigationController = navigationController,
                  navigationController.viewControllers.first !== self {

            navigationController.popViewController(animated: false)
            existingTabBarController?.selectedIndex = 3
        } else {
            existingTabBarController?.selectedIndex = 3
        }
    }

    // Displays a simple confirmation after the court is saved.
    func showSaveAnimation(courtName: String, completion: @escaping () -> Void) {
        let confirmationLabel = UILabel()
        confirmationLabel.text = "✓ Court Saved"
        confirmationLabel.font = UIFont.systemFont(ofSize: 24, weight: .bold)
        confirmationLabel.textAlignment = .center
        confirmationLabel.textColor = .white
        confirmationLabel.backgroundColor = .systemGreen
        confirmationLabel.layer.cornerRadius = 12
        confirmationLabel.clipsToBounds = true
        confirmationLabel.alpha = 0
        confirmationLabel.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(confirmationLabel)

        NSLayoutConstraint.activate([
            confirmationLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            confirmationLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            confirmationLabel.widthAnchor.constraint(equalToConstant: 220),
            confirmationLabel.heightAnchor.constraint(equalToConstant: 60)
        ])

        UIView.animate(withDuration: 0.3, animations: {
            confirmationLabel.alpha = 1
        }, completion: { _ in
            UIView.animate(withDuration: 0.3, delay: 1.0, options: [], animations: {
                confirmationLabel.alpha = 0
            }, completion: { _ in
                confirmationLabel.removeFromSuperview()
                completion()
            })
        })
    }

    // Clears all fields and removes the selected map pin.
    func clearTextFields() {
        courtNameTextField.text = ""
        addressTextField.text = ""
        hoursTextField.text = ""
        numberOfHoopsTextField.text = ""
        courtLocationTextField.text = ""

        if selectedPin != nil {
            mapView.removeAnnotation(selectedPin!)
            selectedPin = nil
        }
    }

    // Dismisses the keyboard when the Return key is pressed.
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        return true
    }

    // Dismisses the keyboard when the user taps outside a text field.
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        view.endEditing(true)
    }
}

