import UIKit
import MapKit
import CoreLocation
import FirebaseAuth
import FirebaseFirestore
import FirebaseStorage

protocol CourtDetailViewControllerDelegate {
    func courtWasSaved(_ court: Court)
}

class CourtDetailViewController: UIViewController, CLLocationManagerDelegate  {
    //tapped court
    
    private let locationManager = CLLocationManager()
    private var userLocation: CLLocation?
    private let db = Firestore.firestore()
    var court: Court!
    var delegate: CourtDetailViewControllerDelegate?
    
    @IBOutlet weak var courtNameLabel: UILabel!
    @IBOutlet weak var addressValueLabel: UILabel!
    @IBOutlet weak var distanceValueLabel: UILabel!
    @IBOutlet weak var hoursValueLabel: UILabel!
    @IBOutlet weak var hoopsValueLabel: UILabel!
    @IBOutlet weak var statusLabel: UILabel!
    @IBOutlet weak var statusDetailLabel: UILabel!
    @IBOutlet weak var updatedLabel: UILabel!
    @IBOutlet weak var mapView: MKMapView!
    @IBOutlet weak var saveCourtButton: UIButton!
    @IBOutlet weak var backButton: UIButton!
    @IBOutlet weak var latestReportImageView: UIImageView!
    @IBOutlet weak var scrollView: UIScrollView!

    override func viewDidLoad() {
        super.viewDidLoad()
        configureBackButton()
        locationManager.delegate = self
        locationManager.requestWhenInUseAuthorization()
        locationManager.startUpdatingLocation()
        
        latestReportImageView.contentMode = .scaleAspectFit
        latestReportImageView.clipsToBounds = true
        latestReportImageView.isHidden = true
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)

        guard let court = court else {
            return
        }

        configureScreen(with: court)
        loadLatestReportPicture()
    }
    
    //gives the back button a liquid glass appearance
    private func configureBackButton() {
        var configuration = UIButton.Configuration.clearGlass()
        configuration.image = UIImage(systemName: "chevron.left")
        configuration.title = "Back"
        configuration.imagePadding = 6
        backButton.configuration = configuration
    }
    
    //returns to the Home screen
    @IBAction func backTapped(_ sender: UIButton) {
        if scrollView.isDragging || scrollView.isDecelerating {
            return
        }

        sender.isEnabled = false

        if isBeingDismissed == false {
            dismiss(animated: true)
        }
    }
    
    //displays info for selected court
    private func configureScreen(with court: Court) {
        courtNameLabel.text = court.name
        addressValueLabel.text = court.address
        hoursValueLabel.text = court.hours
        hoopsValueLabel.text = "\(court.hoops)"

        distanceValueLabel.text = "Finding distance..."

        configureStatus(for: court)
        configureMap(for: court)
    }

    //sisplays the latest active status for the court
    private func configureStatus(for court: Court) {
        let status = getCourtStatus(court: court)
        statusLabel.text = status

        if status == "Open" {
            statusDetailLabel.text = "Courts reported open"
            updatedLabel.text = "Updated \(getCourtReportTime(court: court))"
        } else if status == "Some Space" {
            statusDetailLabel.text = "Some hoops reported open"
            updatedLabel.text = "Updated \(getCourtReportTime(court: court))"
        } else if status == "Full" {
            statusDetailLabel.text = "Courts reported full"
            updatedLabel.text = "Updated \(getCourtReportTime(court: court))"
        } else {
            statusDetailLabel.text = "No active reports"
            updatedLabel.text = "Reports expire after 3 hours"
        }
    }

    //places a ping at the court location
    private func configureMap(for court: Court) {
        let coordinate = CLLocationCoordinate2D(
            latitude: court.latitude,
            longitude: court.longitude
        )
        let annotation = MKPointAnnotation()
        annotation.coordinate = coordinate
        annotation.title = court.name
        mapView.removeAnnotations(mapView.annotations)
        mapView.addAnnotation(annotation)

        let region = MKCoordinateRegion(
            center: coordinate,
            latitudinalMeters: 1200,
            longitudinalMeters: 1200
        )

        mapView.setRegion(region, animated: false)
    }
    
    //loads the newest report picture for the selected court
    private func loadLatestReportPicture() {
        latestReportImageView.image = nil
        latestReportImageView.isHidden = true
        
        if court.documentID.isEmpty {
            return
        }
        
        db.collection("courts")
            .document(court.documentID)
            .collection("reports")
            .order(by: "createdAt", descending: true)
            .getDocuments { snapshot, error in
                
                if let error = error {
                    print("Error loading report picture: \(error)")
                    return
                }
                
                guard let documents = snapshot?.documents,
                      let latestReport = documents.first else {
                    return
                }
                
                let olderReports = Array(documents.dropFirst())
                self.deleteOlderReportPictures(from: olderReports)
                
                let reportData = latestReport.data()
                
                guard let timestamp = reportData["createdAt"] as? Timestamp else {
                    return
                }
                
                let reportDate = timestamp.dateValue()
                let reportAge = Date().timeIntervalSince(reportDate)
                
                if reportAge > 3 * 60 * 60 {
                    if let photoURL = reportData["photoURL"] as? String {
                        self.deleteReportPicture(
                            photoURL: photoURL,
                            reportReference: latestReport.reference
                        )
                    }
                    return
                }
                
                guard let photoURL = reportData["photoURL"] as? String else {
                    return
                }
                
                self.loadReportPicture(from: photoURL)
            }
    }
    
    //deletes pictures from reports that are no longer the newest report
    private func deleteOlderReportPictures(from reports: [QueryDocumentSnapshot]) {
        for report in reports {
            if let photoURL = report.data()["photoURL"] as? String {
                deleteReportPicture(
                    photoURL: photoURL,
                    reportReference: report.reference
                )
            }
        }
    }
    
    //deletes a report picture and removes its saved URL
    private func deleteReportPicture(
        photoURL: String,
        reportReference: DocumentReference
    ) {
        let storageReference = Storage.storage().reference(forURL: photoURL)
        
        storageReference.delete { error in
            if let error = error {
                print("Error deleting report picture: \(error)")
                return
            }
            
            reportReference.updateData([
                "photoURL": FieldValue.delete()
            ]) { error in
                if let error = error {
                    print("Error removing report picture URL: \(error)")
                }
            }
        }
    }
    
    //downloads and displays the report picture
    private func loadReportPicture(from photoURL: String) {
        guard let url = URL(string: photoURL) else {
            return
        }
        
        URLSession.shared.dataTask(with: url) { data, response, error in
            if let error = error {
                print("Error downloading report picture: \(error)")
                return
            }
            
            guard let data = data,
                  let image = UIImage(data: data) else {
                return
            }
            
            DispatchQueue.main.async {
                self.latestReportImageView.image = image
                self.latestReportImageView.isHidden = false
            }
        }.resume()
    }
    
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == "showReportStatus",
           let reportStatusVC =
            segue.destination as? ReportStatusViewController {

            reportStatusVC.court = court
        }
    }
    
    func locationManager(_ manager: CLLocationManager,didUpdateLocations locations: [CLLocation]) {
        guard let currentLocation = locations.last else {
            return
        }
        userLocation = currentLocation
        if let court = court {
            distanceValueLabel.text = getCourtDistance(
                court: court,
                userLocation: currentLocation
            )
        }
        locationManager.stopUpdatingLocation()
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        distanceValueLabel.text = "Distance unavailable"
    }

    //calculates the distance from the user to the court
    private func getCourtDistance(court: Court, userLocation: CLLocation) -> String {
        let courtLocation = CLLocation(
            latitude: court.latitude,
            longitude: court.longitude
        )
        let distanceInMeters =
            userLocation.distance(from: courtLocation)
        let distanceInMiles = distanceInMeters / 1609.34
        return String(format: "%.1f miles", distanceInMiles)
    }

    private func highlightSaveButton() {
        var configuration = saveCourtButton.configuration
        configuration?.background.backgroundColor = UIColor.primaryButtons
        configuration?.baseForegroundColor = UIColor.white
        saveCourtButton.configuration = configuration
    }
    
    @IBAction func saveCourtTapped(_ sender: UIButton) {
        guard let court = court else {
            return
        }

        guard let userID = Auth.auth().currentUser?.uid else {
            showSaveError(message: "You must be logged in to save a court.")
            return
        }

        let savedCourtData: [String: Any] = [
            "name": court.name,
            "address": court.address,
            "hours": court.hours,
            "hoops": court.hoops,
            "latitude": court.latitude,
            "longitude": court.longitude,
            "status": getCourtStatus(court: court),
            "courtID": court.documentID,
            "createdAt": FieldValue.serverTimestamp()
        ]

        db.collection("users")
        .document(userID)
        .collection("savedCourts")
        .document(court.documentID)
        .setData(savedCourtData) { error in

            if let error = error {
                self.showSaveError(
                    message: error.localizedDescription
                )
                return
            }
            
            CourtNotificationObserver.shared.addListener(for: court.documentID)
            self.highlightSaveButton()
            self.showCourtSaved()
        }
    }
    
    private func showCourtSaved() {
        let alert = UIAlertController(
            title: "Court Saved",
            message: "This court was added to My Courts.",
            preferredStyle: .alert
        )

        alert.addAction(
            UIAlertAction(
                title: "OK",
                style: .default
            ) { _ in
                self.dismiss(animated: true)
            }
        )

        present(alert, animated: true)
    }
    
    private func showSaveError(message: String) {
        let alert = UIAlertController(
            title: "Unable to Save Court",
            message: message,
            preferredStyle: .alert
        )

        alert.addAction(
            UIAlertAction(
                title: "OK",
                style: .default
            )
        )

        present(alert, animated: true)
    }
}
