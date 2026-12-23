//  Project: Pull Up
//  Author: Jay Bhalala
//  Course: CS371L

import UIKit
import MapKit
import CoreLocation
import FirebaseCore
import FirebaseFirestore

class MapViewController: UIViewController, MKMapViewDelegate, CLLocationManagerDelegate {

    @IBOutlet weak var addButton: UIButton!
    @IBOutlet weak var mapView: MKMapView!

    // the firestore db, the array of court pins currently on the map, and location stuff to center the map on the user
    let db = Firestore.firestore()
    var courtPins = [MKPointAnnotation]()
    var locationManager: CLLocationManager = CLLocationManager()
    var zoomedToUser = false

    // set up the map to show the user's location, ask for location permission, and style the add court button
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Map"
        mapView.delegate = self
        mapView.showsUserLocation = true
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        locationManager.requestWhenInUseAuthorization()
        locationManager.startUpdatingLocation()
        
        // Sets style for the add buton
        var config = addButton.configuration
        var attributedTitle = AttributedString("Add Court")
        attributedTitle.font = UIFont(name: "DMSans-Bold", size: 16)
        config?.attributedTitle = attributedTitle
        addButton.configuration = config
    }

    // every time the screen shows up, clear the old pins and pull every court from firestore, then drop a pin for each one with its name and current status
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        db.collection("courts").getDocuments() { (querySnapshot, error) in
            if let error = error {
                print("Error getting documents: \(error)")
            } else {
                self.mapView.removeAnnotations(self.courtPins)
                self.courtPins = [MKPointAnnotation]()
                for document in querySnapshot!.documents {
                    if let name = document.data()["name"] as? String,
                       let address = document.data()["address"] as? String,
                       let hours = document.data()["hours"] as? String,
                       let hoops = document.data()["hoops"] as? Int,
                       let latitude = document.data()["latitude"] as? Double,
                       let longitude = document.data()["longitude"] as? Double {
                        let status = document.data()["status"] as? String ?? "No Recent Report"
                        var lastReport: Date? = nil
                        if let timestamp = document.data()["lastReport"] as? Timestamp {
                            lastReport = timestamp.dateValue()
                        }
                        let court = Court(name: name, address: address, hours: hours, hoops: hoops, latitude: latitude, longitude: longitude, status: status, lastReport: lastReport, documentID: document.documentID)
                        let pin = MKPointAnnotation()
                        pin.coordinate = CLLocationCoordinate2D(latitude: court.latitude, longitude: court.longitude)
                        pin.title = court.name
                        pin.subtitle = getCourtStatus(court: court)
                        self.courtPins.append(pin)
                        self.mapView.addAnnotation(pin)
                    }
                }
            }
        }
    }

    // zoom the map in on the user's location the first time we find out where they are
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        if zoomedToUser {
            return
        }
        zoomedToUser = true
        let latestLocation: CLLocation = locations[locations.count - 1]
        let region = MKCoordinateRegion(
            center: latestLocation.coordinate,
            latitudinalMeters: 2000.0,
            longitudinalMeters: 2000.0)
        mapView.setRegion(region, animated: true)
    }

    // zoom the map in by cutting the visible region in half when the plus button is pressed
    @IBAction func zoomInPressed(_ sender: Any) {
        var region = mapView.region
        region.span.latitudeDelta = region.span.latitudeDelta * 0.5
        region.span.longitudeDelta = region.span.longitudeDelta * 0.5
        mapView.setRegion(region, animated: true)
    }

    // zoom the map out by doubling the visible region when the minus button is pressed
    @IBAction func zoomOutPressed(_ sender: Any) {
        var region = mapView.region
        region.span.latitudeDelta = min(region.span.latitudeDelta * 2.0, 180.0)
        region.span.longitudeDelta = min(region.span.longitudeDelta * 2.0, 180.0)
        mapView.setRegion(region, animated: true)
    }
}
